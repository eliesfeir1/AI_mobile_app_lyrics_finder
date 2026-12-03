import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/strings.dart';
import '../../state/providers.dart';

/// First-launch language choice. Saved permanently; changeable in Settings.
class LanguageScreen extends ConsumerStatefulWidget {
  const LanguageScreen({super.key});

  @override
  ConsumerState<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends ConsumerState<LanguageScreen> {
  String _lang = 'en';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = S(_lang);
    return Directionality(
      textDirection: _lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 56, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('welcome'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                    color: c.accent,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  s.t('pickLanguage'),
                  style: AppFonts.heading(
                    TextStyle(
                      fontSize: 36,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1,
                      color: c.text,
                    ),
                    arabic: _lang == 'ar',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  s.t('languageHint'),
                  style: TextStyle(fontSize: 16, height: 1.5, color: c.muted),
                ),
                const SizedBox(height: 32),
                _LanguageCard(
                  title: 'English',
                  subtitle: s.t('ltr'),
                  selected: _lang == 'en',
                  onTap: () => setState(() => _lang = 'en'),
                ),
                const SizedBox(height: 14),
                _LanguageCard(
                  title: 'العربية',
                  subtitle: s.t('rtl'),
                  selected: _lang == 'ar',
                  arabic: true,
                  onTap: () => setState(() => _lang = 'ar'),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: c.accent,
                      foregroundColor: c.onAccent,
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () {
                      ref.read(settingsProvider.notifier).setLanguage(_lang);
                      context.go('/search');
                    },
                    child: Text(s.t('continue')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.arabic = false,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final bool arabic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.accent.withValues(alpha: 0.12) : c.surface,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: selected ? c.accent : c.border,
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppFonts.heading(
                          TextStyle(
                            fontSize: arabic ? 30 : 28,
                            fontWeight: FontWeight.w700,
                            color: c.text,
                          ),
                          arabic: arabic,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 14, color: c.muted),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? c.accent : Colors.transparent,
                    border: Border.all(
                      color: selected ? c.accent : c.border,
                      width: 2,
                    ),
                  ),
                  child: selected
                      ? Icon(Icons.check, size: 16, color: c.onAccent)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
