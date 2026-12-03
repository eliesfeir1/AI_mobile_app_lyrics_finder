import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lyrics_finder/app.dart';
import 'package:lyrics_finder/core/app_theme.dart';
import 'package:lyrics_finder/data/models.dart';
import 'package:lyrics_finder/state/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_http.dart';

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
}) async {
  AppFonts.enabled = false;
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      prefsProvider.overrideWithValue(sp),
      // Never hit the network from widget tests.
      dioProvider.overrideWithValue(offlineDio()),
    ],
  );
  addTearDown(container.dispose);
  tester.view.physicalSize = const Size(1170, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const LyricsFinderApp(),
    ),
  );
  return container;
}

void main() {
  testWidgets('splash content is centered horizontally', (tester) async {
    await _pumpApp(tester);
    await tester.pump(const Duration(milliseconds: 200));
    final screenCenter =
        tester.view.physicalSize.width / tester.view.devicePixelRatio / 2;
    for (final text in [
      'Lyrics Finder',
      'باحث الكلمات',
      'Getting your songs ready…',
    ]) {
      final dx = tester.getCenter(find.text(text)).dx;
      expect(dx, closeTo(screenCenter, 1), reason: text);
    }
    // Let the splash finish so no timers stay pending.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('first launch: splash → language → search (Arabic, RTL)', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    expect(find.text('Lyrics Finder'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Pick your language'), findsOneWidget);
    // Theme defaults to following the phone.
    expect(container.read(settingsProvider).themeMode, ThemeMode.system);
    expect(container.read(settingsProvider).languageCode, isNull);

    await tester.tap(find.text('العربية'));
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(container.read(settingsProvider).languageCode, 'ar');
    expect(find.text('ابحث عن الكلمات'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.text('ابحث عن الكلمات')));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('returning user skips the language screen', (tester) async {
    await _pumpApp(tester, prefs: {'language': 'en'});
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Find lyrics'), findsOneWidget);
    expect(find.text('Pick your language'), findsNothing);
  });

  testWidgets('country filter narrows the curated artist list', (tester) async {
    final container = await _pumpApp(tester, prefs: {'language': 'en'});
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('Fairuz'), findsOneWidget);
    expect(find.text('Amr Diab'), findsOneWidget);

    container.read(searchFiltersProvider.notifier).setCountry('LB');
    await tester.pumpAndSettle();
    expect(find.text('Fairuz'), findsOneWidget);
    expect(find.text('Melhem Barakat'), findsOneWidget);
    expect(find.text('Amr Diab'), findsNothing);

    // Remembered for next launch.
    expect(container.read(settingsProvider).lastCountry, 'LB');

    container.read(searchFiltersProvider.notifier).setCountry(null);
    await tester.pumpAndSettle();
    expect(find.text('Amr Diab'), findsOneWidget);
  });

  testWidgets('bundled hymn shows lyrics and a working chords toggle', (
    tester,
  ) async {
    final container = await _pumpApp(tester, prefs: {'language': 'en'});
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    final song = const Song(
      title: 'Amazing Grace',
      artist: 'John Newton',
      worship: true,
      hymnId: 'amazing-grace',
    );
    // Open the lyrics route the same way the app does.
    final ctx = tester.element(find.text('Find lyrics'));
    final router = GoRouter.of(ctx);
    router.push('/lyrics', extra: song);
    await tester.pumpAndSettle();

    expect(find.text('Amazing Grace'), findsWidgets);
    // Chords are on by default → chord letters and transpose control visible.
    expect(find.text('G '), findsWidgets);
    expect(find.text('Key G'), findsOneWidget);

    await tester.tap(find.byTooltip('Transpose up'));
    await tester.pump();
    expect(find.text('Key G#'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('Key G#'), findsNothing);

    // Favorites toggle persists.
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();
    expect(container.read(favoritesProvider).single.title, 'Amazing Grace');
  });

  group('persistence', () {
    test('favorites and history survive a restart', () async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final a = ProviderContainer(
        overrides: [prefsProvider.overrideWithValue(sp)],
      );
      const song = Song(title: 'Hello', artist: 'Adele');
      a.read(favoritesProvider.notifier).toggle(song);
      a.read(historyProvider.notifier)
        ..add(kind: HistoryKind.song, title: 'Hello', artist: 'Adele')
        ..add(kind: HistoryKind.song, title: 'Hello', artist: 'Adele');
      expect(a.read(historyProvider).length, 1, reason: 'duplicates collapse');
      a.dispose();

      final b = ProviderContainer(
        overrides: [prefsProvider.overrideWithValue(sp)],
      );
      addTearDown(b.dispose);
      expect(b.read(favoritesProvider).single.title, 'Hello');
      expect(b.read(historyProvider).single.artist, 'Adele');

      b.read(favoritesProvider.notifier).toggle(song);
      expect(b.read(favoritesProvider), isEmpty);
      b.read(historyProvider.notifier).clear();
      expect(b.read(historyProvider), isEmpty);
    });

    test(
      'settings: theme defaults to system and country can be forgotten',
      () async {
        SharedPreferences.setMockInitialValues({});
        final sp = await SharedPreferences.getInstance();
        final c = ProviderContainer(
          overrides: [prefsProvider.overrideWithValue(sp)],
        );
        addTearDown(c.dispose);
        expect(c.read(settingsProvider).themeMode, ThemeMode.system);
        c.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
        expect(sp.getString('theme_mode'), 'dark');
        c.read(searchFiltersProvider.notifier).setCountry('EG');
        expect(sp.getString('last_country'), 'EG');
        c.read(settingsProvider.notifier).setRememberCountry(false);
        expect(sp.getString('last_country'), isNull);
      },
    );
  });
}
