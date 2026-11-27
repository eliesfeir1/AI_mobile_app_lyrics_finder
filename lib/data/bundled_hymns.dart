import 'chordpro.dart';
import 'models.dart';

/// Public-domain hymns bundled with the app, with chords in ChordPro format.
/// They work offline and are the guaranteed source of chords.
class Hymn {
  const Hymn({
    required this.id,
    required this.title,
    required this.author,
    required this.chordPro,
    this.altTitles = const [],
  });

  final String id;
  final String title;
  final String author;
  final String chordPro;
  final List<String> altTitles;

  Song toSong() => Song(
        title: title,
        artist: author,
        worship: true,
        hymnId: id,
      );

  String get plainLyrics => ChordPro.toPlain(chordPro);
}

const kHymns = <Hymn>[
  Hymn(
    id: 'amazing-grace',
    title: 'Amazing Grace',
    author: 'John Newton',
    chordPro: '''
[G]Amazing [G7]grace, how [C]sweet the [G]sound
That [G]saved a [Em]wretch like [D]me
I [G]once was [G7]lost, but [C]now am [G]found
Was [G]blind but [D]now I [G]see

'Twas [G]grace that [G7]taught my [C]heart to [G]fear
And [G]grace my [Em]fears re[D]lieved
How [G]precious [G7]did that [C]grace ap[G]pear
The [G]hour I [D]first be[G]lieved

Through [G]many [G7]dangers, [C]toils and [G]snares
I [G]have al[Em]ready [D]come
'Tis [G]grace hath [G7]brought me [C]safe thus [G]far
And [G]grace will [D]lead me [G]home
''',
  ),
  Hymn(
    id: 'amazing-grace-ar',
    title: 'نعمة عجيبة',
    author: 'جون نيوتن',
    altTitles: ['Amazing Grace Arabic', 'نعمه عجيبه'],
    chordPro: '''
[G]نعمةٌ [C]عجيبة ما [G]أحلى صوتها
أنقذتْ [Em]تائهًا [D]مثلي
كنتُ [G]ضائعًا [C]فوجدتني [G]اليوم
كنتُ [G]أعمى [D]والآنَ [G]أُبصر
''',
  ),
  Hymn(
    id: 'holy-holy-holy',
    title: 'Holy, Holy, Holy',
    author: 'Reginald Heber',
    chordPro: '''
[D]Holy, [G]holy, [D]holy! Lord [A]God Al[D]mighty!
[D]Early in the [G]morning our [D]song shall [A]rise to [D]Thee
[D]Holy, [G]holy, [D]holy! Mer[A]ciful and [D]mighty!
[D]God in [G]three Per[D]sons, bless[A]ed Trin[D]ity
''',
  ),
  Hymn(
    id: 'silent-night',
    title: 'Silent Night',
    author: 'Joseph Mohr',
    chordPro: '''
[G]Silent night, holy night
All is [D]calm, all is [G]bright
Round yon [C]virgin, [G]mother and child
Holy [C]infant so [G]tender and mild
[D]Sleep in [G]heavenly [D]peace
[D]Sleep in [G]heavenly [G]peace
''',
  ),
];

/// Hymns matching a free-text query (title, alt title or author).
List<Hymn> searchHymns(String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const [];
  return kHymns.where((h) {
    final hay = [h.title, h.author, ...h.altTitles].join(' ').toLowerCase();
    return hay.contains(q);
  }).toList();
}

Hymn? hymnById(String? id) {
  if (id == null) return null;
  for (final h in kHymns) {
    if (h.id == id) return h;
  }
  return null;
}
