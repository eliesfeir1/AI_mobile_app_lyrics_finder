import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api.dart';
import '../data/models.dart';
import '../data/repository.dart';

// ---------------------------------------------------------------- services

final prefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('prefsProvider must be overridden'),
);

final dioProvider = Provider<Dio>((ref) => buildDio());

final deezerApiProvider = Provider<DeezerApi>(
  (ref) => DeezerApi(ref.watch(dioProvider)),
);

final catalogProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(
    ref.watch(deezerApiProvider),
    MusicBrainzApi(ref.watch(dioProvider)),
    ref.watch(prefsProvider),
  );
});

/// Photo of an artist looked up by name on Deezer (cached for the session).
/// Used for artists that come without a photo, e.g. the curated suggestions
/// and MusicBrainz results. Null when nothing is found or the lookup fails.
final artistImageProvider = FutureProvider.family<String?, String>((
  ref,
  name,
) async {
  try {
    return (await ref.read(deezerApiProvider).findArtist(name))?.imageUrl;
  } catch (_) {
    return null;
  }
});

final lyricsRepoProvider = Provider<LyricsRepository>((ref) {
  return LyricsRepository(
    LyricsApi(ref.watch(dioProvider)),
    ref.watch(prefsProvider),
  );
});

// ---------------------------------------------------------------- settings

class Settings {
  const Settings({
    this.languageCode,
    this.themeMode = ThemeMode.system,
    this.chordsDefault = true,
    this.rememberCountry = true,
    this.lastCountry,
  });

  /// null until the user picks a language on first launch.
  final String? languageCode;
  final ThemeMode themeMode;
  final bool chordsDefault;
  final bool rememberCountry;
  final String? lastCountry;

  Settings copyWith({
    String? languageCode,
    ThemeMode? themeMode,
    bool? chordsDefault,
    bool? rememberCountry,
    String? lastCountry,
    bool clearLastCountry = false,
  }) => Settings(
    languageCode: languageCode ?? this.languageCode,
    themeMode: themeMode ?? this.themeMode,
    chordsDefault: chordsDefault ?? this.chordsDefault,
    rememberCountry: rememberCountry ?? this.rememberCountry,
    lastCountry: clearLastCountry ? null : (lastCountry ?? this.lastCountry),
  );
}

class SettingsNotifier extends Notifier<Settings> {
  static const _kLang = 'language';
  static const _kTheme = 'theme_mode';
  static const _kChords = 'chords_default';
  static const _kRemember = 'remember_country';
  static const _kCountry = 'last_country';

  SharedPreferences get _p => ref.read(prefsProvider);

  @override
  Settings build() {
    final p = ref.read(prefsProvider);
    return Settings(
      languageCode: p.getString(_kLang),
      // First launch defaults to "system": follows the phone's light/dark.
      themeMode: switch (p.getString(_kTheme)) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      chordsDefault: p.getBool(_kChords) ?? true,
      rememberCountry: p.getBool(_kRemember) ?? true,
      lastCountry: p.getString(_kCountry),
    );
  }

  void setLanguage(String code) {
    _p.setString(_kLang, code);
    state = state.copyWith(languageCode: code);
  }

  void setThemeMode(ThemeMode mode) {
    _p.setString(_kTheme, mode.name);
    state = state.copyWith(themeMode: mode);
  }

  void setChordsDefault(bool v) {
    _p.setBool(_kChords, v);
    state = state.copyWith(chordsDefault: v);
  }

  void setRememberCountry(bool v) {
    _p.setBool(_kRemember, v);
    if (!v) _p.remove(_kCountry);
    state = state.copyWith(rememberCountry: v, clearLastCountry: !v);
  }

  void saveCountry(String? code) {
    if (!state.rememberCountry) return;
    if (code == null) {
      _p.remove(_kCountry);
      state = state.copyWith(clearLastCountry: true);
    } else {
      _p.setString(_kCountry, code);
      state = state.copyWith(lastCountry: code);
    }
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(
  SettingsNotifier.new,
);

// --------------------------------------------------------------- favorites

class FavoritesNotifier extends Notifier<List<Song>> {
  static const _key = 'favorites';

  @override
  List<Song> build() =>
      Song.decodeList(ref.read(prefsProvider).getString(_key));

  void _save() =>
      ref.read(prefsProvider).setString(_key, Song.encodeList(state));

  bool contains(Song s) => state.any((e) => e.key == s.key);

  void toggle(Song s) {
    if (contains(s)) {
      state = state.where((e) => e.key != s.key).toList();
    } else {
      state = [s, ...state];
    }
    _save();
  }

  void remove(Song s) {
    state = state.where((e) => e.key != s.key).toList();
    _save();
  }

  void insertAt(int index, Song s) {
    if (contains(s)) return;
    final list = [...state];
    list.insert(index.clamp(0, list.length), s);
    state = list;
    _save();
  }
}

final favoritesProvider = NotifierProvider<FavoritesNotifier, List<Song>>(
  FavoritesNotifier.new,
);

// ----------------------------------------------------------------- history

class HistoryNotifier extends Notifier<List<HistoryEntry>> {
  static const _key = 'history';
  static const _max = 300;

  @override
  List<HistoryEntry> build() =>
      HistoryEntry.decodeList(ref.read(prefsProvider).getString(_key));

  void _save() =>
      ref.read(prefsProvider).setString(_key, HistoryEntry.encodeList(state));

  void add({
    required HistoryKind kind,
    required String title,
    required String artist,
    String? countryCode,
  }) {
    final now = DateTime.now();
    // Replace an identical recent entry instead of duplicating it.
    final rest = state
        .where(
          (e) => !(e.kind == kind && e.title == title && e.artist == artist),
        )
        .toList();
    final entry = HistoryEntry(
      id: '${now.microsecondsSinceEpoch}',
      kind: kind,
      title: title,
      artist: artist,
      countryCode: countryCode,
      time: now,
    );
    state = [entry, ...rest].take(_max).toList();
    _save();
  }

  void remove(String id) {
    state = state.where((e) => e.id != id).toList();
    _save();
  }

  void clear() {
    state = [];
    _save();
  }
}

final historyProvider = NotifierProvider<HistoryNotifier, List<HistoryEntry>>(
  HistoryNotifier.new,
);

// ------------------------------------------------------------ user chords

class UserChordsNotifier extends Notifier<Map<String, String>> {
  static const _key = 'user_chords';

  @override
  Map<String, String> build() {
    final raw = ref.read(prefsProvider).getString(_key);
    if (raw == null) return {};
    try {
      return Map<String, String>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  void set(Song song, String? chordPro) {
    final map = {...state};
    if (chordPro == null || chordPro.trim().isEmpty) {
      map.remove(song.key);
    } else {
      map[song.key] = chordPro;
    }
    state = map;
    ref.read(prefsProvider).setString(_key, jsonEncode(map));
  }
}

final userChordsProvider =
    NotifierProvider<UserChordsNotifier, Map<String, String>>(
      UserChordsNotifier.new,
    );

// ------------------------------------------------------------ search state

enum SearchMode { artist, song }

class SearchFilters {
  const SearchFilters({
    this.mode = SearchMode.artist,
    this.category = Category.all,
    this.countryCode,
    this.query = '',
  });

  final SearchMode mode;
  final Category category;
  final String? countryCode;
  final String query;

  SearchFilters copyWith({
    SearchMode? mode,
    Category? category,
    String? countryCode,
    bool clearCountry = false,
    String? query,
  }) => SearchFilters(
    mode: mode ?? this.mode,
    category: category ?? this.category,
    countryCode: clearCountry ? null : (countryCode ?? this.countryCode),
    query: query ?? this.query,
  );
}

class SearchFiltersNotifier extends Notifier<SearchFilters> {
  @override
  SearchFilters build() {
    final s = ref.read(settingsProvider);
    return SearchFilters(countryCode: s.rememberCountry ? s.lastCountry : null);
  }

  void setMode(SearchMode m) => state = state.copyWith(mode: m);
  void setCategory(Category c) => state = state.copyWith(category: c);
  void setQuery(String q) => state = state.copyWith(query: q);

  void setCountry(String? code) {
    state = code == null
        ? state.copyWith(clearCountry: true)
        : state.copyWith(countryCode: code);
    ref.read(settingsProvider.notifier).saveCountry(code);
  }
}

final searchFiltersProvider =
    NotifierProvider<SearchFiltersNotifier, SearchFilters>(
      SearchFiltersNotifier.new,
    );

final artistResultsProvider = FutureProvider.autoDispose<List<Artist>>((
  ref,
) async {
  final f = ref.watch(searchFiltersProvider);
  return ref
      .read(catalogProvider)
      .findArtists(
        query: f.query,
        category: f.category,
        countryCode: f.countryCode,
      );
});

final songResultsProvider = FutureProvider.autoDispose<List<Song>>((ref) async {
  final f = ref.watch(searchFiltersProvider);
  return ref
      .read(catalogProvider)
      .findSongs(
        query: f.query,
        category: f.category,
        countryCode: f.countryCode,
      );
});

/// Songs by one artist, optionally filtered by song name: (artist, query).
final artistSongsProvider = FutureProvider.autoDispose
    .family<List<Song>, (String, String)>((ref, args) {
      return ref.read(catalogProvider).artistSongs(args.$1, args.$2);
    });

final lyricsProvider = FutureProvider.autoDispose.family<LyricsResult, Song>((
  ref,
  song,
) {
  return ref.read(lyricsRepoProvider).fetch(song);
});
