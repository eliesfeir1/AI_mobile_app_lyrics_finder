import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/strings.dart';

/// Bottom navigation: a floating pill with Search / Favorites / History.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.s;
    final items = [
      (Icons.search_rounded, s.t('navSearch')),
      (Icons.favorite_border_rounded, s.t('navFavorites')),
      (Icons.history_rounded, s.t('navHistory')),
    ];
    return Scaffold(
      body: shell,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: c.surface2,
              borderRadius: BorderRadius.circular(34),
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: shell.currentIndex == i,
                      label: items[i].$2,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(30),
                        onTap: () => shell.goBranch(
                          i,
                          initialLocation: i == shell.currentIndex,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              items[i].$1,
                              size: 24,
                              color: shell.currentIndex == i
                                  ? c.accent
                                  : c.muted,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              items[i].$2,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: shell.currentIndex == i
                                    ? c.accent
                                    : c.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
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
