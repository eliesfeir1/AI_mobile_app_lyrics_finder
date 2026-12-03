import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'bundled_hymns.dart';
import 'chordpro.dart';
import 'models.dart';
import 'popular_artists.dart';

enum Category { all, worship, pop }

/// Where the lyrics for a song came from.
class LyricsResult {
  const LyricsResult(this.text, this.source);
  final String text;
  final String source;
}

class LyricsNotFound implements Exception {
  const LyricsNotFound();
}

/// Search logic combining Deezer (artists, tracks), MusicBrainz (artist
/// country) and the bundled hymn library.
class CatalogRepository {
  CatalogRepository(this._deezer, this._mb, this._prefs);

  final DeezerApi _deezer;
  final MusicBrainzApi _mb;
  final SharedPreferences _prefs;

  static const _countryCacheKey = 'artist_country_cache';

  /// Max new MusicBrainz lookups per search (it is rate limited to 1/s).
  static const _maxCountryLookups = 4;

  // ------------------------------------------------------------- artists

  Future<List<Artist>> findArtists({
    required String query,
    required Category category,
    String? countryCode,
  }) async {
    final q = query.trim();
    final worshipFlag = switch (category) {
      Category.worship => true,
      Category.pop => false,
      Category.all => null,
    };

    if (category == Category.worship) {
      final curated = curatedArtists(
        countryCode: countryCode,
        worship: true,
        query: q,
      );
      if (curated.isNotEmpty || q.isEmpty) return curated;
      // Fall back to a normal search with a worship hint.
      return _typedSearch('$q worship', countryCode);
    }

    if (q.isEmpty) {
      return curatedArtists(countryCode: countryCode, worship: worshipFlag);
    }
    final typed = await _typedSearch(q, countryCode);
    if (worshipFlag == false) {
      final worshipNames = kPopularArtists
          .where((a) => a.worship)
          .map((a) => normalizeName(a.name))
          .toSet();
      return typed
          .where((a) => !worshipNames.contains(normalizeName(a.name)))
          .toList();
    }
    return typed;
  }

  /// Typed artist search. Deezer finds the artists (with photos and ids); with
  /// a country selected they are filtered by country, and MusicBrainz plus the
  /// curated list add artists Deezer ranks lower.
  Future<List<Artist>> _typedSearch(String q, String? countryCode) async {
    if (countryCode == null) return _deezer.searchArtists(q);

    final resolver = _CountryResolver(_prefs, _mb);
    List<Artist> fromDeezer = const [];
    try {
      fromDeezer = await _deezer.searchArtists(q, limit: 15);
    } on ApiException {
      // Still try the other sources below.
    }
    final inCountry = <Artist>[];
    for (final a in fromDeezer) {
      final c = await resolver.countryOf(a.name);
      if (c == countryCode) inCountry.add(a.copyWith(countryCode: c));
    }
    await resolver.save();

    var fromMb = const <Artist>[];
    try {
      fromMb = await _mb.searchArtists(q, countryCode);
    } on ApiException {
      // Optional source.
    }
    final curated = curatedArtists(countryCode: countryCode, query: q);

    // Merge, preferring entries that already have a photo / Deezer id.
    final byName = <String, Artist>{};
    for (final a in [...inCountry, ...curated, ...fromMb]) {
      final k = normalizeName(a.name);
      final old = byName[k];
      if (old == null) {
        byName[k] = a;
      } else {
        byName[k] = old.copyWith(
          imageUrl: old.imageUrl ?? a.imageUrl,
          id: old.id ?? a.id,
          countryCode: old.countryCode ?? a.countryCode,
          worship: old.worship || a.worship,
        );
      }
    }
    return byName.values.toList();
  }

  // --------------------------------------------------------------- songs

  /// Search songs by name only (any artist). Optional filters narrow results.
  Future<List<Song>> findSongs({
    required String query,
    required Category category,
    String? countryCode,
  }) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final hymns = category == Category.pop || countryCode != null
        ? <Song>[]
        : searchHymns(q).map((h) => h.toSong()).toList();
    var tracks = await _deezer.searchTracks(
      category == Category.worship ? '$q worship' : q,
    );
    if (countryCode != null) {
      tracks = await _filterSongsByCountry(tracks, countryCode);
    }
    return [...hymns, ...tracks];
  }

  /// Songs of one artist, optionally narrowed by a song name.
  ///
  /// Combines the artist's top tracks with several searches so the list is as
  /// complete as a search by song name would be.
  Future<List<Song>> artistSongs(String artist, String query) async {
    final q = query.trim();
    final qNorm = normalizeName(q);

    final hymns = kHymns
        .where(
          (h) =>
              sameArtist(h.author, artist) &&
              (q.isEmpty || normalizeName(h.title).contains(qNorm)),
        )
        .map((h) => h.toSong())
        .toList();

    Artist? deezerArtist;
    try {
      deezerArtist = await _deezer.findArtist(artist);
    } on ApiException {
      deezerArtist = null;
    }
    final fallbackImage = deezerArtist?.imageUrl;
    final name = artist;

    // Run every source at once; a source that fails is skipped.
    var failures = 0;
    Future<List<Song>> safe(Future<List<Song>> f) async {
      try {
        return await f;
      } on ApiException {
        failures++;
        return const [];
      }
    }

    final combined = q.isEmpty ? name : '$name $q';
    final results = await Future.wait([
      if (deezerArtist?.id != null)
        safe(_deezer.artistTop(deezerArtist!.id!)).then(
          (list) => q.isEmpty
              ? list
              : list
                    .where((s) => normalizeName(s.title).contains(qNorm))
                    .toList(),
        ),
      safe(_deezer.searchTracks(combined, limit: 100)),
      safe(_deezer.searchTracks(combined, limit: 100, index: 100)),
      if (q.isNotEmpty) safe(_deezer.searchTracks(q, limit: 100)),
    ]);

    if (failures > 0 && failures == results.length && hymns.isEmpty) {
      throw ApiException('All song sources failed');
    }

    final seen = <String>{};
    final out = <Song>[...hymns];
    seen.addAll(hymns.map((h) => h.key));
    for (final list in results) {
      for (final s in list) {
        if (!sameArtist(s.artist, artist)) continue;
        if (seen.add(s.key)) {
          out.add(
            s.imageUrl == null && fallbackImage != null
                ? Song(
                    title: s.title,
                    artist: s.artist,
                    countryCode: s.countryCode,
                    imageUrl: fallbackImage,
                    durationSec: s.durationSec,
                  )
                : s,
          );
        }
      }
    }
    return out;
  }

  /// Keeps only tracks whose artist is from [code].
  Future<List<Song>> _filterSongsByCountry(
    List<Song> tracks,
    String code,
  ) async {
    final resolver = _CountryResolver(_prefs, _mb);
    final result = <Song>[];
    for (final t in tracks) {
      final c = await resolver.countryOf(t.artist);
      if (c == code) {
        result.add(
          Song(
            title: t.title,
            artist: t.artist,
            countryCode: c,
            imageUrl: t.imageUrl,
            durationSec: t.durationSec,
          ),
        );
      }
    }
    await resolver.save();
    return result;
  }
}

/// Finds the country of an artist: curated list → cache → MusicBrainz (a few
/// new lookups per search, then cached on the device).
class _CountryResolver {
  _CountryResolver(this._prefs, this._mb) : _cache = _load(_prefs);

  final SharedPreferences _prefs;
  final MusicBrainzApi _mb;
  final Map<String, String> _cache;
  int _lookups = 0;
  bool _dirty = false;

  static Map<String, String> _load(SharedPreferences p) {
    final raw = p.getString(CatalogRepository._countryCacheKey);
    if (raw == null) return {};
    try {
      return Map<String, String>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  static final _curated = {
    for (final a in kPopularArtists)
      if (a.countryCode != null) normalizeName(a.name): a.countryCode!,
  };

  Future<String?> countryOf(String artist) async {
    final key = normalizeName(artist);
    if (key.isEmpty) return null;
    final known = _curated[key] ?? _cache[key];
    if (known != null) return known.isEmpty ? null : known;
    if (_lookups >= CatalogRepository._maxCountryLookups) return null;
    _lookups++;
    final c = await _mb.countryOf(artist) ?? '';
    _cache[key] = c;
    _dirty = true;
    return c.isEmpty ? null : c;
  }

  Future<void> save() async {
    if (!_dirty) return;
    await _prefs.setString(
      CatalogRepository._countryCacheKey,
      jsonEncode(_cache),
    );
  }
}

/// Lyrics lookup chain: bundled hymn → cache → LRCLIB → lyrics.ovh.
class LyricsRepository {
  LyricsRepository(this._api, this._prefs);

  final LyricsApi _api;
  final SharedPreferences _prefs;

  static const _cachePrefix = 'lyrics_cache:';
  static const _indexKey = 'lyrics_cache_index';
  static const _maxCached = 60;

  Future<LyricsResult> fetch(Song song) async {
    final hymn = hymnById(song.hymnId);
    if (hymn != null) {
      return LyricsResult(hymn.plainLyrics, 'bundled');
    }
    final cached = _prefs.getString('$_cachePrefix${song.key}');
    if (cached != null) {
      final j = jsonDecode(cached) as Map<String, dynamic>;
      return LyricsResult(j['text'] as String, j['source'] as String);
    }
    final fromLrclib = await _api.lrclib(song);
    if (fromLrclib != null) return _store(song, fromLrclib, 'LRCLIB');
    final fromOvh = await _api.lyricsOvh(song);
    if (fromOvh != null) return _store(song, fromOvh, 'lyrics.ovh');
    throw const LyricsNotFound();
  }

  Future<LyricsResult> _store(Song song, String text, String source) async {
    await _prefs.setString(
      '$_cachePrefix${song.key}',
      jsonEncode({'text': text, 'source': source}),
    );
    final index = _prefs.getStringList(_indexKey) ?? <String>[];
    index.remove(song.key);
    index.add(song.key);
    while (index.length > _maxCached) {
      await _prefs.remove('$_cachePrefix${index.removeAt(0)}');
    }
    await _prefs.setStringList(_indexKey, index);
    return LyricsResult(text, source);
  }

  /// Chords for a song: user-added first, then the bundled hymn library.
  /// Returns ChordPro text, or null when none exist.
  static String? chordsFor(Song song, Map<String, String> userChords) {
    final mine = userChords[song.key];
    if (mine != null && ChordPro.hasChords(mine)) return mine;
    return hymnById(song.hymnId)?.chordPro;
  }
}
