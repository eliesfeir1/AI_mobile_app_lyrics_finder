# Lyrics Finder

A free, cross-platform (Flutter) app for finding song lyrics in **Arabic and English**, with optional **chords above the lyrics**, worship songs, favorites and history. Targets **Android 11 (API 30) and above**; the iOS project is included too.

## Features

- **Splash screen** with animated logo and a circular progress ring.
- **App language** (English / العربية) chosen once on first launch, saved, and changeable in Settings. Arabic switches the whole UI to right-to-left.
- **Search by artist** (with suggestions) or **directly by song name** — no artist or country needed if you only remember the title.
- **Optional artist-country filter** (e.g. Lebanon → Fairuz, Melhem Barakat…). Leave it on "Any country" to search everyone.
- **Categories:** All / Worship / Pop & other.
- **Lyrics screen** with font size, copy, share and a **Chords switch** with transpose (±). Chords show above the lyrics.
- **Favorites** (heart on every song, removable with undo) and **History** (text search, Today / 7 days / 30 days / custom date range, delete one, clear all with confirmation).
- **Light / dark theme** that follows the phone's setting automatically (including on first launch). You can force Light or Dark in Settings.

## Data sources (all free, no API keys, no backend)

| Need | Source |
| --- | --- |
| Artists, tracks, photos | [Deezer public API](https://developers.deezer.com/api) |
| Artist country filter | [MusicBrainz](https://musicbrainz.org/doc/MusicBrainz_API) (rate limited to ~1 request/second; the app spaces requests out) |
| Lyrics | [LRCLIB](https://lrclib.net), then [lyrics.ovh](https://lyricsovh.docs.apiary.io) as fallback |
| Chords | Bundled public-domain hymns (ChordPro) + chords you add yourself (saved on the device) |

### Honest limitations

- Free community lyrics sources don't have every song, and Arabic coverage is thinner than English. The app shows a clear "not found" state.
- There is no free, legal chord API. Chords come from the bundled hymn library (`lib/data/bundled_hymns.dart`) or from chords you paste in ChordPro style (for example `[G]Amazing [C]grace`). Songs without chords show an "Add chords" button.
- MusicBrainz is community data; some artists have no country recorded and won't appear under a country filter.
- Lyrics are copyrighted. This project is meant for **personal / learning use**; it stores nothing but a small on-device cache.

## Run it

Requires a recent stable Flutter SDK.

```bash
flutter pub get
flutter run            # on an Android 11+ device or emulator
flutter test           # unit + widget tests
flutter analyze
flutter build apk --release
```

`android/app/build.gradle.kts` sets `minSdk = 30`.

A GitHub Actions workflow (`.github/workflows/build.yml`) analyzes, tests and builds an APK on every push; the APK is attached to the run as an artifact.

## Project layout

```
lib/
  core/        theme, colors, translations (en/ar), router
  data/        models, API clients, repositories, ChordPro parser, bundled hymns
  state/       Riverpod providers (settings, favorites, history, search)
  features/    splash, language, search, lyrics, favorites, history, settings, shell
  widgets/     shared UI pieces
test/          unit and widget tests
```

## Design

The UI follows the design canvas made during planning (dark theme, violet accent, amber chords). Light mode uses the same layout with a light palette (`lib/core/app_colors.dart`).
