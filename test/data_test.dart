import 'package:flutter_test/flutter_test.dart';
import 'package:lyrics_finder/data/bundled_hymns.dart';
import 'package:lyrics_finder/data/chordpro.dart';
import 'package:lyrics_finder/data/models.dart';
import 'package:lyrics_finder/data/popular_artists.dart';

void main() {
  group('ChordPro', () {
    test('parses chords above the right words', () {
      final lines = ChordPro.parse('[G]Amazing [C]grace\n\nThat [D]saved');
      expect(lines.length, 3);
      expect(lines[0].segments.map((s) => s.chord), ['G', 'C']);
      expect(lines[0].segments.map((s) => s.text), ['Amazing ', 'grace']);
      expect(lines[1].isBlank, isTrue);
      expect(lines[2].segments.first.chord, '');
      expect(lines[2].segments.last.chord, 'D');
    });

    test('ignores directives and trims blank edges', () {
      final lines = ChordPro.parse('{title: X}\n\n[G]Hi\n\n');
      expect(lines.length, 1);
      expect(lines.single.plain, 'Hi');
    });

    test('toPlain strips chords', () {
      expect(ChordPro.toPlain('[G]Amazing [C]grace'), 'Amazing grace');
      expect(ChordPro.hasChords('no chords here'), isFalse);
      expect(ChordPro.hasChords('a [Am]b'), isTrue);
    });

    test('transposes up, down, flats and slash chords', () {
      expect(ChordPro.transposeChord('G', 2), 'A');
      expect(ChordPro.transposeChord('G', -1), 'F#');
      expect(ChordPro.transposeChord('Am7', 3), 'Cm7');
      expect(ChordPro.transposeChord('Bb', 1), 'B');
      expect(ChordPro.transposeChord('C/G', 2), 'D/A');
      expect(ChordPro.transposeChord('B', 1), 'C');
      expect(ChordPro.transposeChord('G', 12), 'G');
      expect(ChordPro.transposeChord('', 5), '');
    });
  });

  group('Bundled hymns', () {
    test('every hymn has chords and plain lyrics', () {
      for (final h in kHymns) {
        expect(ChordPro.hasChords(h.chordPro), isTrue, reason: h.id);
        expect(h.plainLyrics.isNotEmpty, isTrue, reason: h.id);
        expect(h.toSong().hymnId, h.id);
      }
    });

    test('search matches title, alt title and author', () {
      expect(
        searchHymns('amazing').map((h) => h.id),
        contains('amazing-grace'),
      );
      expect(
        searchHymns('نعمة').map((h) => h.id),
        contains('amazing-grace-ar'),
      );
      expect(searchHymns('heber').single.id, 'holy-holy-holy');
      expect(searchHymns(''), isEmpty);
    });
  });

  group('Curated artists', () {
    test('filters by country and worship flag', () {
      final lb = curatedArtists(countryCode: 'LB');
      expect(lb.map((a) => a.name), containsAll(['Fairuz', 'Melhem Barakat']));
      expect(lb.every((a) => a.countryCode == 'LB'), isTrue);
      final worship = curatedArtists(worship: true);
      expect(worship.every((a) => a.worship), isTrue);
      expect(
        curatedArtists(query: 'fai').map((a) => a.name),
        contains('Fairuz'),
      );
    });
  });

  group('Song', () {
    test('key is case-insensitive and json round trips', () {
      const a = Song(title: 'Hello', artist: 'Adele');
      const b = Song(title: 'hello', artist: 'ADELE');
      expect(a, b);
      final back = Song.decodeList(Song.encodeList([a]));
      expect(back.single.title, 'Hello');
      expect(Song.decodeList('not json'), isEmpty);
    });
  });

  group('History filter', () {
    final now = DateTime(2026, 11, 27, 12);
    HistoryEntry e(String id, String title, String artist, int daysAgo) =>
        HistoryEntry(
          id: id,
          kind: HistoryKind.song,
          title: title,
          artist: artist,
          time: now.subtract(Duration(days: daysAgo)),
        );
    final all = [
      e('1', 'Habaitak', 'Fairuz', 0),
      e('2', 'Hello', 'Adele', 3),
      e('3', 'Oceans', 'Hillsong United', 20),
      e('4', 'Old song', 'Someone', 60),
    ];

    test('presets', () {
      expect(
        filterHistory(
          all,
          range: HistoryRange.today,
          now: now,
        ).map((x) => x.id),
        ['1'],
      );
      expect(
        filterHistory(
          all,
          range: HistoryRange.last7,
          now: now,
        ).map((x) => x.id),
        ['1', '2'],
      );
      expect(
        filterHistory(
          all,
          range: HistoryRange.last30,
          now: now,
        ).map((x) => x.id),
        ['1', '2', '3'],
      );
    });

    test('text query and custom range', () {
      expect(filterHistory(all, query: 'adele', now: now).map((x) => x.id), [
        '2',
      ]);
      final custom = filterHistory(
        all,
        range: HistoryRange.custom,
        from: DateTime(2026, 9, 1),
        to: DateTime(2026, 10, 1),
        now: now,
      );
      expect(custom.map((x) => x.id), ['4']);
    });
  });
}
