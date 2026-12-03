import 'dart:convert';

class Country {
  const Country(this.code, this.en, this.ar);
  final String code;
  final String en;
  final String ar;

  String name(String lang) => lang == 'ar' ? ar : en;
}

class Artist {
  const Artist({
    required this.name,
    this.imageUrl,
    this.countryCode,
    this.worship = false,
    this.id,
  });

  final String name;
  final String? imageUrl;
  final String? countryCode;
  final bool worship;

  /// Deezer artist id when known.
  final int? id;

  Artist copyWith({
    String? imageUrl,
    String? countryCode,
    bool? worship,
    int? id,
  }) => Artist(
    name: name,
    imageUrl: imageUrl ?? this.imageUrl,
    countryCode: countryCode ?? this.countryCode,
    worship: worship ?? this.worship,
    id: id ?? this.id,
  );
}

/// Lower-cased name without spaces/punctuation, used to compare names that
/// come from different services ("Wael Kfoury" vs "wael  kfoury").
String normalizeName(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');

/// True when two artist names refer to the same artist (tolerant of extra
/// words like "Fairuz & Rahbani Brothers").
bool sameArtist(String a, String b) {
  final x = normalizeName(a);
  final y = normalizeName(b);
  if (x.isEmpty || y.isEmpty) return false;
  if (x == y) return true;
  if (x.length < 4 || y.length < 4) return false;
  return x.contains(y) || y.contains(x);
}

class Song {
  const Song({
    required this.title,
    required this.artist,
    this.countryCode,
    this.imageUrl,
    this.durationSec,
    this.worship = false,
    this.hymnId,
  });

  final String title;
  final String artist;
  final String? countryCode;
  final String? imageUrl;
  final int? durationSec;
  final bool worship;

  /// Set when the song comes from the bundled hymn library.
  final String? hymnId;

  /// Stable key used for favorites, caches and user-added chords.
  String get key =>
      '${artist.trim().toLowerCase()}|${title.trim().toLowerCase()}';

  @override
  bool operator ==(Object other) => other is Song && other.key == key;

  @override
  int get hashCode => key.hashCode;

  Map<String, dynamic> toJson() => {
    'title': title,
    'artist': artist,
    'countryCode': countryCode,
    'imageUrl': imageUrl,
    'durationSec': durationSec,
    'worship': worship,
    'hymnId': hymnId,
  };

  factory Song.fromJson(Map<String, dynamic> j) => Song(
    title: j['title'] as String,
    artist: j['artist'] as String,
    countryCode: j['countryCode'] as String?,
    imageUrl: j['imageUrl'] as String?,
    durationSec: j['durationSec'] as int?,
    worship: j['worship'] as bool? ?? false,
    hymnId: j['hymnId'] as String?,
  );

  static String encodeList(List<Song> songs) =>
      jsonEncode(songs.map((s) => s.toJson()).toList());

  static List<Song> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => Song.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }
}

enum HistoryKind { artist, song }

class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.kind,
    required this.title,
    required this.artist,
    required this.time,
    this.countryCode,
  });

  final String id;
  final HistoryKind kind;

  /// Song title, or the artist name for artist searches.
  final String title;
  final String artist;
  final String? countryCode;
  final DateTime time;

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'title': title,
    'artist': artist,
    'countryCode': countryCode,
    'time': time.toIso8601String(),
  };

  factory HistoryEntry.fromJson(Map<String, dynamic> j) => HistoryEntry(
    id: j['id'] as String,
    kind: HistoryKind.values.firstWhere(
      (k) => k.name == j['kind'],
      orElse: () => HistoryKind.song,
    ),
    title: j['title'] as String,
    artist: j['artist'] as String,
    countryCode: j['countryCode'] as String?,
    time: DateTime.parse(j['time'] as String),
  );

  static String encodeList(List<HistoryEntry> list) =>
      jsonEncode(list.map((e) => e.toJson()).toList());

  static List<HistoryEntry> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List)
          .map(
            (e) => HistoryEntry.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }
}

/// Date presets for the History filter.
enum HistoryRange { today, last7, last30, custom }

/// Pure filtering used by the History screen (unit tested).
List<HistoryEntry> filterHistory(
  List<HistoryEntry> entries, {
  String query = '',
  HistoryRange range = HistoryRange.last30,
  DateTime? from,
  DateTime? to,
  required DateTime now,
}) {
  final q = query.trim().toLowerCase();
  final startOfToday = DateTime(now.year, now.month, now.day);
  DateTime? start;
  DateTime? end;
  switch (range) {
    case HistoryRange.today:
      start = startOfToday;
    case HistoryRange.last7:
      start = startOfToday.subtract(const Duration(days: 6));
    case HistoryRange.last30:
      start = startOfToday.subtract(const Duration(days: 29));
    case HistoryRange.custom:
      if (from != null) start = DateTime(from.year, from.month, from.day);
      if (to != null) end = DateTime(to.year, to.month, to.day + 1);
  }
  final out = entries.where((e) {
    if (start != null && e.time.isBefore(start)) return false;
    if (end != null && !e.time.isBefore(end)) return false;
    if (q.isEmpty) return true;
    return '${e.title} ${e.artist}'.toLowerCase().contains(q);
  }).toList();
  out.sort((a, b) => b.time.compareTo(a.time));
  return out;
}
