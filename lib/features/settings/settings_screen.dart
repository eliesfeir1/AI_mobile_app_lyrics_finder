import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/strings.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final c = context.colors;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final themeIndex = switch (settings.themeMode) {
      ThemeMode.system => 0,
      ThemeMode.light => 1,
      ThemeMode.dark => 2,
    };
    final themeNote = [
      s.t('themeSystem'),
      s.t('themeLight'),
      s.t('themeDark'),
    ][themeIndex];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          children: [
            Row(
              children: [
                RoundIconButton(
                  icon: Directionality.of(context) == TextDirection.rtl
                      ? Icons.arrow_forward_rounded
                      : Icons.arrow_back_rounded,
                  label: s.t('back'),
                  onPressed: () => context.pop(),
                ),
                const SizedBox(width: 14),
                ScreenTitle(s.t('settings')),
              ],
            ),
            const SizedBox(height: 24),
            SectionLabel(s.t('appLanguage')),
            const SizedBox(height: 8),
            Segmented(
              labels: const ['English', 'العربية'],
              index: settings.languageCode == 'ar' ? 1 : 0,
              onChanged: (i) => notifier.setLanguage(i == 1 ? 'ar' : 'en'),
            ),
            const SizedBox(height: 8),
            Text(
              s.t('savedOnDevice'),
              style: TextStyle(fontSize: 13, color: c.muted),
            ),
            const SizedBox(height: 24),
            SectionLabel(s.t('appearance')),
            const SizedBox(height: 8),
            Segmented(
              labels: [s.t('system'), s.t('light'), s.t('dark')],
              index: themeIndex,
              onChanged: (i) => notifier.setThemeMode(
                [ThemeMode.system, ThemeMode.light, ThemeMode.dark][i],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              themeNote,
              style: TextStyle(fontSize: 13, height: 1.5, color: c.muted),
            ),
            const SizedBox(height: 24),
            SectionLabel(s.t('searchLyrics')),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.border),
              ),
              child: Column(
                children: [
                  _SwitchRow(
                    title: s.t('rememberCountry'),
                    subtitle: s.t('rememberCountryHint'),
                    value: settings.rememberCountry,
                    onChanged: notifier.setRememberCountry,
                  ),
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: c.border,
                  ),
                  _SwitchRow(
                    title: s.t('chordsDefault'),
                    subtitle: s.t('chordsDefaultHint'),
                    value: settings.chordsDefault,
                    onChanged: notifier.setChordsDefault,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SectionLabel(s.t('about')),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.border),
              ),
              child: Text(
                s.t('aboutText'),
                style: TextStyle(fontSize: 14, height: 1.5, color: c.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: c.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 13, color: c.muted)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: c.onAccent,
            activeTrackColor: c.accent,
          ),
        ],
      ),
    );
  }
}
