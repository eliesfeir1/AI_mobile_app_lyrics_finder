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
      final curated =
          curatedArtists(countryCode: countryCode, worship: true, query: q);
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
          .map((a) => a.name.toLowerCase())
          .toSet();
      return typed
          .where((a) => !worshipNames.contains(a.name.toLowerCase()))
          .toList();
    }
    return typed;
  }

  Future<List<Artist>> _typedSearch(String q, String? countryCode) async {
    if (countryCode == null) return _deezer.searchArtists(q);
    final curated = curatedArtists(countryCode: countryCode, query: q);
    final fromMb = await _mb.searchArtists(q, countryCode);
    final seen = <String>{};
    final out = <Artist>[];
    for (final a in [...curated, ...fromMb]) {
      if (seen.add(a.name.toLowerCase())) out.add(a);
    }
    return out;
  }

  /// Search songs by name only (any artist). Optional filters narrow results.
  Future<List<Song>> findSongs({
    required String query,
    required Category category,
    String? countryCode,
  }) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final hymns = category == Category.pop
        ? <Song>[]
        : searchHymns(q).map((h) => h.toSong()).toList();
    if (category == Category.worship && countryCode != null) {
      // Bundled hymns have no country; only show them for unfiltered search.
      hymns.clear();
    }
    var tracks = await _deezer.searchTracks(
      category == Category.worship ? '$q worship' : q,
    );
    if (countryCode != null) {
      tracks = await _filterByCountry(tracks, countryCode);
    }
    return [...hymns, ...tracks];
  }

  /// Songs of one artist, optionally filtered by a song name.
  Future<List<Song>> artistSongs(String artist, String query) async {
    final hymns = kHymns
        .where((h) =>
            h.author.toLowerCase() == artist.toLowerCase() &&
            (query.trim().isEmpty ||
                h.title.toLowerCase().contains(query.trim().toLowerCase())))
        .map((h) => h.toSong())
        .toList();
    final tracks = await _deezer.searchTracks(query, artist: artist);
    final lower = artist.toLowerCase();
    final exact = tracks.where((t) => t.artist.toLowerCase() == lower).toList();
    return [...hymns, if (exact.isNotEmpty) ...exact else ...tracks];
  }

  Map<String, String> _loadCountryCache() {
    final raw = _prefs.getString(_countryCacheKey);
    if (raw == null) return {};
    try {
      return Map<String, String>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  /// Keeps only tracks whose artist is from [countryCode]. Looks up at most a
  /// few new artists per search (MusicBrainz is rate limited) and caches them.
  Future<List<Song>> _filterByCountry(List<Song> tracks, String code) async {
    final cache = _loadCountryCache();
    final curated = {
      for (final a in kPopularArtists)
        if (a.countryCode != null) a.name.toLowerCase(): a.countryCode!,
    };
    var lookups = 0;
    final result = <Song>[];
    for (final t in tracks) {
      final name = t.artist.toLowerCase();
      var c = cache[name] ?? curated[name];
      if (c == null && lookups < 6) {
        lookups++;
        c = await _mb.countryOf(t.artist) ?? '';
        cache[name] = c;
      }
      if (c == code) {
        result.add(Song(
          title: t.title,
          artist: t.artist,
          countryCode: c,
          imageUrl: t.imageUrl,
          durationSec: t.durationSec,
        ));
      }
    }
    await _prefs.setString(_countryCacheKey, jsonEncode(cache));
    return result;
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
