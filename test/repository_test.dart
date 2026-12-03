import 'package:flutter_test/flutter_test.dart';
import 'package:lyrics_finder/data/api.dart';
import 'package:lyrics_finder/data/models.dart';
import 'package:lyrics_finder/data/repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_http.dart';

Future<CatalogRepository> _repo(Object? Function(Uri) handler) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final dio = fakeDio(handler);
  return CatalogRepository(
    DeezerApi(dio),
    MusicBrainzApi(dio, minInterval: Duration.zero),
    prefs,
  );
}

void main() {
  group('artist songs are complete', () {
    Object? handler(Uri u) {
      final path = u.path;
      final q = u.queryParameters['q'];
      final index = u.queryParameters['index'];
      if (path == '/search/artist') {
        return deezerList([
          {'id': 1, 'name': 'Wael Kfoury', 'picture_medium': 'wael.jpg'},
        ]);
      }
      if (path == '/artist/1/top') {
        return deezerList([
          track('Ma32oul Tshati Bi Ab', 'Wael Kfoury'),
          track('Sare2li Omri', 'Wael Kfoury'),
          track('Hekm El Alb', 'Wael Kfoury'),
        ]);
      }
      if (path == '/search/track') {
        if (q == 'Wael Kfoury' && index == null) {
          return deezerList([
            track('Hekm El Alb', 'Wael Kfoury', pic: 'wael.jpg'), // duplicate
            track('Habibi Ya Albi', 'Wael Kfoury', pic: 'wael.jpg'),
            track('Ya Mahla', 'Acid Arab', pic: 'acid.jpg'), // other artist
          ]);
        }
        if (q == 'Wael Kfoury' && index == '100') {
          return deezerList([track('Ghareeb', 'Wael Kfoury')]);
        }
        if (q == 'Wael Kfoury Hekm' || q == 'Hekm') {
          return deezerList([
            track('Hekm El Alb', 'Wael Kfoury', pic: 'wael.jpg'),
            track('Hekm', 'Someone Else'),
          ]);
        }
      }
      return deezerList([]);
    }

    test('merges top tracks and searches, drops other artists', () async {
      final repo = await _repo(handler);
      final songs = await repo.artistSongs('Wael Kfoury', '');
      final titles = songs.map((s) => s.title).toList();
      expect(
        titles,
        unorderedEquals([
          'Ma32oul Tshati Bi Ab',
          'Sare2li Omri',
          'Hekm El Alb',
          'Habibi Ya Albi',
          'Ghareeb',
        ]),
      );
      expect(songs.every((s) => s.artist == 'Wael Kfoury'), isTrue);
      // Songs without their own photo get the artist photo.
      expect(songs.every((s) => s.imageUrl == 'wael.jpg'), isTrue);
    });

    test('narrows by song name and still ignores other artists', () async {
      final repo = await _repo(handler);
      final songs = await repo.artistSongs('Wael Kfoury', 'Hekm');
      expect(songs.map((s) => s.title), ['Hekm El Alb']);
    });

    test('fails when every source is down', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final dio = offlineDio();
      final repo = CatalogRepository(
        DeezerApi(dio),
        MusicBrainzApi(dio, minInterval: Duration.zero),
        prefs,
      );
      expect(
        () => repo.artistSongs('Anyone', ''),
        throwsA(isA<ApiException>()),
      );
    });

    test('bundled hymns appear for their author', () async {
      final repo = await _repo((_) => deezerList([]));
      final songs = await repo.artistSongs('John Newton', '');
      expect(songs.single.title, 'Amazing Grace');
      expect(songs.single.hymnId, 'amazing-grace');
    });
  });

  group('artist search with a country', () {
    Object? handler(Uri u) {
      if (u.path == '/search/artist') {
        return {
          'data': [
            {'id': 1, 'name': 'Wael Kfoury', 'picture_medium': 'w.jpg'},
            {'id': 2, 'name': 'Wael Jassar', 'picture_medium': 'j.jpg'},
            {'id': 3, 'name': 'Wael Other', 'picture_medium': 'o.jpg'},
          ],
        };
      }
      if (u.host == 'musicbrainz.org') {
        final query = u.queryParameters['query'] ?? '';
        if (query.contains('AND country:LB')) {
          return {
            'artists': [
              {'name': 'Wael Kfoury', 'country': 'LB'},
              {'name': 'وائل جسار', 'country': 'LB'},
            ],
          };
        }
        if (query.contains('Wael Jassar')) {
          return {
            'artists': [
              {'name': 'Wael Jassar', 'country': 'LB'},
            ],
          };
        }
        if (query.contains('Wael Other')) {
          return {
            'artists': [
              {'name': 'Wael Other', 'country': 'EG'},
            ],
          };
        }
      }
      return deezerList([]);
    }

    test(
      'keeps only artists from that country and keeps their photos',
      () async {
        final repo = await _repo(handler);
        final artists = await repo.findArtists(
          query: 'wael',
          category: Category.all,
          countryCode: 'LB',
        );
        final names = artists.map((a) => a.name).toList();
        expect(names, containsAll(['Wael Kfoury', 'Wael Jassar', 'وائل جسار']));
        expect(names, isNot(contains('Wael Other')));
        final wael = artists.firstWhere((a) => a.name == 'Wael Kfoury');
        expect(wael.imageUrl, 'w.jpg');
        expect(wael.id, 1);
      },
    );

    test(
      'empty query with a country shows curated artists of that country',
      () async {
        final repo = await _repo(handler);
        final artists = await repo.findArtists(
          query: '',
          category: Category.all,
          countryCode: 'LB',
        );
        expect(artists.map((a) => a.name), contains('Fairuz'));
        expect(artists.every((a) => a.countryCode == 'LB'), isTrue);
      },
    );
  });

  group('song search', () {
    Object? handler(Uri u) {
      if (u.path == '/search/track') {
        return deezerList([
          track('Song A', 'Wael Kfoury', pic: 'w.jpg'),
          track('Song B', 'Adele', pic: 'a.jpg'),
        ]);
      }
      return deezerList([]);
    }

    test('any country returns everything', () async {
      final repo = await _repo(handler);
      final songs = await repo.findSongs(query: 'song', category: Category.all);
      expect(songs.map((s) => s.title), ['Song A', 'Song B']);
    });

    test('country filter keeps only that country\'s artists', () async {
      final repo = await _repo(handler);
      final songs = await repo.findSongs(
        query: 'song',
        category: Category.all,
        countryCode: 'LB',
      );
      expect(songs.map((s) => s.artist), ['Wael Kfoury']);
    });

    test('bundled hymns are included for matching names', () async {
      final repo = await _repo(handler);
      final songs = await repo.findSongs(
        query: 'amazing',
        category: Category.all,
      );
      expect(songs.first.hymnId, 'amazing-grace');
    });

    test('empty query returns nothing', () async {
      final repo = await _repo(handler);
      expect(
        await repo.findSongs(query: '  ', category: Category.all),
        isEmpty,
      );
    });
  });

  group('names', () {
    test('sameArtist is tolerant but not sloppy', () {
      expect(sameArtist('Wael Kfoury', 'wael  kfoury'), isTrue);
      expect(sameArtist('Fairuz', 'Fairuz & Rahbani Brothers'), isTrue);
      expect(sameArtist('Adele', 'Adele Adkins'), isTrue);
      expect(sameArtist('Wael Kfoury', 'Acid Arab'), isFalse);
      expect(sameArtist('', 'x'), isFalse);
      expect(
        sameArtist('Amr', 'Amr Diab'),
        isFalse,
        reason: 'too short to trust',
      );
    });
  });
}
