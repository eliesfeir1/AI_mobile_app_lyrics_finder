import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/app_theme.dart';
import 'core/router.dart';
import 'state/providers.dart';

class LyricsFinderApp extends ConsumerStatefulWidget {
  const LyricsFinderApp({super.key});

  @override
  ConsumerState<LyricsFinderApp> createState() => _LyricsFinderAppState();
}

class _LyricsFinderAppState extends ConsumerState<LyricsFinderApp> {
  late final GoRouter _router = buildRouter();

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode ?? 'en';
    final arabic = lang == 'ar';
    return MaterialApp.router(
      title: 'Lyrics Finder',
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      locale: Locale(lang),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // ThemeMode.system (the default) follows the phone's light/dark setting.
      themeMode: settings.themeMode,
      theme: AppTheme.build(Brightness.light, arabic: arabic),
      darkTheme: AppTheme.build(Brightness.dark, arabic: arabic),
    );
  }
}
