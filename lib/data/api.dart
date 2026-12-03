import 'dart:async';

import 'package:dio/dio.dart';

import 'models.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => 'ApiException: $message';
}

Dio buildDio() => Dio(
  BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    headers: {
      // MusicBrainz asks clients to identify themselves.
      'User-Agent': 'LyricsFinder/1.0 (personal learning project)',
      'Accept': 'application/json',
    },
  ),
);

/// Deezer public API (no key needed): artist and track search.
class DeezerApi {
  DeezerApi(this._dio);
  final Dio _dio;

  static const _base = 'https://api.deezer.com';

  Future<List<Artist>> searchArtists(String query, {int limit = 25}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '$_base/search/artist',
        queryParameters: {'q': query, 'limit': limit},
      );
      final data = (res.data?['data'] as List?) ?? const [];
      return data
          .map(
            (e) => Artist(
              name: e['name'] as String,
              imageUrl: e['picture_medium'] as String?,
              id: (e['id'] as num?)?.toInt(),
            ),
          )
          .toList();
    } on DioException catch (e) {
      throw ApiException(e.message ?? 'Deezer request failed');
    }
  }

  /// Best Deezer match for an artist name (exact normalized match preferred).
  Future<Artist?> findArtist(String name) async {
    final list = await searchArtists(name, limit: 5);
    if (list.isEmpty) return null;
    final n = normalizeName(name);
    return list.firstWhere(
      (a) => normalizeName(a.name) == n,
      orElse: () => list.first,
    );
  }

  /// The artist's most popular tracks (up to 100).
  Future<List<Song>> artistTop(int artistId, {int limit = 100}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '$_base/artist/$artistId/top',
        queryParameters: {'limit': limit},
      );
      return _tracks(res.data?['data']);
    } on DioException catch (e) {
      throw ApiException(e.message ?? 'Deezer request failed');
    }
  }

  List<Song> _tracks(dynamic data) {
    final seen = <String>{};
    final out = <Song>[];
    for (final e in (data as List?) ?? const []) {
      final a = e['artist'] as Map?;
      final song = Song(
        title: _clean(e['title'] as String),
        artist: (a?['name'] as String?) ?? '',
        imageUrl: (a?['picture_medium'] as String?),
        durationSec: (e['duration'] as num?)?.toInt(),
      );
      if (song.artist.isEmpty) continue;
      if (seen.add(song.key)) out.add(song);
    }
    return out;
  }

  /// Free-text track search (any artist). [index] skips results (paging).
  Future<List<Song>> searchTracks(
    String query, {
    int limit = 40,
    int index = 0,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '$_base/search/track',
        queryParameters: {
          'q': query,
          'limit': limit,
          if (index > 0) 'index': index,
        },
      );
      return _tracks(res.data?['data']);
    } on DioException catch (e) {
      throw ApiException(e.message ?? 'Deezer request failed');
    }
  }

  /// Removes noise like "(Remastered 2011)" for better lyric matching.
  static String _clean(String title) => title
      .replaceAll(
        RegExp(
          r'\s*[\(\[][^\)\]]*(remaster|version|edit|mono|stereo)[^\)\]]*[\)\]]',
          caseSensitive: false,
        ),
        '',
      )
      .trim();
}

/// MusicBrainz (free, no key): artist search by country. Rate limited to
/// ~1 request per second, so calls are spaced out.
class MusicBrainzApi {
  MusicBrainzApi(
    this._dio, {
    this.minInterval = const Duration(milliseconds: 1100),
  });
  final Dio _dio;

  /// Minimum time between requests (MusicBrainz allows ~1 per second).
  final Duration minInterval;

  static const _base = 'https://musicbrainz.org/ws/2';
  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);
  Future<void> _queue = Future.value();

  Future<T> _throttled<T>(Future<T> Function() job) {
    final completer = Completer<T>();
    _queue = _queue.then((_) async {
      final wait = minInterval - DateTime.now().difference(_last);
      if (!wait.isNegative) await Future<void>.delayed(wait);
      try {
        completer.complete(await job());
      } catch (e, st) {
        completer.completeError(e, st);
      } finally {
        _last = DateTime.now();
      }
    });
    return completer.future;
  }

  static String _escape(String s) =>
      s.replaceAll(RegExp(r'[+\-&|!(){}\[\]^"~*?:\\/]'), ' ').trim();

  /// Artists whose name matches [query] and whose country is [countryCode].
  Future<List<Artist>> searchArtists(String query, String countryCode) {
    final q = _escape(query);
    return _throttled(() async {
      try {
        final res = await _dio.get<Map<String, dynamic>>(
          '$_base/artist/',
          queryParameters: {
            'query': 'artist:($q*) AND country:$countryCode',
            'fmt': 'json',
            'limit': 20,
          },
        );
        final list = (res.data?['artists'] as List?) ?? const [];
        return list
            .map(
              (e) => Artist(
                name: e['name'] as String,
                countryCode: e['country'] as String? ?? countryCode,
              ),
            )
            .toList();
      } on DioException catch (e) {
        throw ApiException(e.message ?? 'MusicBrainz request failed');
      }
    });
  }

  /// Best-effort country code of an artist (null when unknown).
  Future<String?> countryOf(String artistName) {
    final q = _escape(artistName);
    if (q.isEmpty) return Future.value(null);
    return _throttled(() async {
      try {
        final res = await _dio.get<Map<String, dynamic>>(
          '$_base/artist/',
          queryParameters: {'query': 'artist:"$q"', 'fmt': 'json', 'limit': 1},
        );
        final list = (res.data?['artists'] as List?) ?? const [];
        if (list.isEmpty) return null;
        return list.first['country'] as String?;
      } on DioException {
        return null;
      }
    });
  }
}

/// Lyrics from free sources. Returns null when a source has no lyrics.
class LyricsApi {
  LyricsApi(this._dio);
  final Dio _dio;

  Future<String?> lrclib(Song song) async {
    try {
      final res = await _dio.get<dynamic>(
        'https://lrclib.net/api/get',
        queryParameters: {
          'artist_name': song.artist,
          'track_name': song.title,
          if (song.durationSec != null) 'duration': song.durationSec,
        },
      );
      final text = _plain(res.data);
      if (text != null) return text;
    } on DioException {
      // fall through to search
    }
    try {
      final res = await _dio.get<dynamic>(
        'https://lrclib.net/api/search',
        queryParameters: {'q': '${song.artist} ${song.title}'},
      );
      if (res.data is List) {
        for (final item in res.data as List) {
          final text = _plain(item);
          if (text != null) return text;
        }
      }
    } on DioException {
      return null;
    }
    return null;
  }

  static String? _plain(dynamic data) {
    if (data is! Map) return null;
    final v = data['plainLyrics'];
    if (v is String && v.trim().isNotEmpty) return v.trim();
    return null;
  }

  Future<String?> lyricsOvh(Song song) async {
    try {
      final res = await _dio.get<dynamic>(
        'https://api.lyrics.ovh/v1/${Uri.encodeComponent(song.artist)}/${Uri.encodeComponent(song.title)}',
      );
      final v = (res.data is Map) ? res.data['lyrics'] : null;
      if (v is String && v.trim().isNotEmpty) {
        return v.replaceAll('\r\n', '\n').trim();
      }
    } on DioException {
      return null;
    }
    return null;
  }
}
