/// A piece of a lyric line, optionally with a chord printed above it.
class ChordSegment {
  const ChordSegment(this.chord, this.text);
  final String chord;
  final String text;
}

/// One line of a song: a list of segments (empty list = blank line).
class ChordLine {
  const ChordLine(this.segments);
  final List<ChordSegment> segments;

  bool get isBlank => segments.isEmpty;
  bool get hasChords => segments.any((s) => s.chord.isNotEmpty);
  String get plain => segments.map((s) => s.text).join();
}

class ChordPro {
  static final _chordRe = RegExp(r'\[([^\]]*)\]');

  /// Parses ChordPro text such as `[G]Amazing [C]grace`.
  /// Directives like `{title: ...}` are ignored.
  static List<ChordLine> parse(String source) {
    final lines = <ChordLine>[];
    for (final raw in source.replaceAll('\r\n', '\n').split('\n')) {
      final line = raw.trimRight();
      if (line.startsWith('{') && line.endsWith('}')) continue;
      if (line.trim().isEmpty) {
        lines.add(const ChordLine([]));
        continue;
      }
      final segs = <ChordSegment>[];
      var last = 0;
      String pendingChord = '';
      for (final m in _chordRe.allMatches(line)) {
        final before = line.substring(last, m.start);
        if (before.isNotEmpty || pendingChord.isNotEmpty) {
          segs.add(ChordSegment(pendingChord, before));
        }
        pendingChord = m.group(1)!.trim();
        last = m.end;
      }
      final tail = line.substring(last);
      if (tail.isNotEmpty || pendingChord.isNotEmpty) {
        segs.add(ChordSegment(pendingChord, tail));
      }
      lines.add(ChordLine(segs));
    }
    // Trim leading/trailing blank lines.
    while (lines.isNotEmpty && lines.first.isBlank) {
      lines.removeAt(0);
    }
    while (lines.isNotEmpty && lines.last.isBlank) {
      lines.removeLast();
    }
    return lines;
  }

  /// Plain lyrics (chords removed).
  static String toPlain(String source) =>
      parse(source).map((l) => l.plain).join('\n');

  /// True when the text contains at least one `[chord]`.
  static bool hasChords(String source) => _chordRe.hasMatch(source);

  static const _sharps = [
    'C',
    'C#',
    'D',
    'D#',
    'E',
    'F',
    'F#',
    'G',
    'G#',
    'A',
    'A#',
    'B',
  ];
  static const _flatToSharp = {
    'Db': 'C#',
    'Eb': 'D#',
    'Gb': 'F#',
    'Ab': 'G#',
    'Bb': 'A#',
    'Cb': 'B',
    'Fb': 'E',
  };

  static String _transposeRoot(String root, int steps) {
    final norm = _flatToSharp[root] ?? root;
    final i = _sharps.indexOf(norm);
    if (i < 0) return root;
    return _sharps[((i + steps) % 12 + 12) % 12];
  }

  /// Transposes a single chord name like `Am7`, `F#m`, `Bb`, `C/G`.
  static String transposeChord(String chord, int steps) {
    if (chord.isEmpty || steps % 12 == 0) return chord;
    final parts = chord.split('/');
    String one(String c) {
      final m = RegExp(r'^([A-G][#b]?)(.*)$').firstMatch(c);
      if (m == null) return c;
      return _transposeRoot(m.group(1)!, steps) + m.group(2)!;
    }

    return parts.map(one).join('/');
  }
}
