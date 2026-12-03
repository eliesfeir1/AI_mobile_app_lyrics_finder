import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/strings.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';
import '../navigation.dart';

/// Saved songs. The heart removes an item (with undo).
class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final c = context.colors;
    final favs = ref.watch(favoritesProvider);
    final count = favs.length == 1
        ? s.t('songCount1')
        : s.t('songsCount', {'n': '${favs.length}'});
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(child: ScreenTitle(s.t('favorites'))),
                  Text(count, style: TextStyle(fontSize: 14, color: c.muted)),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: favs.isEmpty
                    ? EmptyState(
                        icon: Icons.favorite_border_rounded,
                        title: s.t('noFavorites'),
                        message: s.t('noFavoritesHint'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: favs.length,
                        itemBuilder: (context, i) {
                          final song = favs[i];
                          return Dismissible(
                            key: ValueKey(song.key),
                            background: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: c.danger.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            onDismissed: (_) => _remove(context, ref, song, i),
                            child: SongTile(
                              song: song,
                              onTap: () => openLyrics(context, ref, song),
                              trailing: IconButton(
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                tooltip: s.t('removeFav'),
                                onPressed: () => _remove(context, ref, song, i),
                                icon: Icon(Icons.favorite, color: c.heart),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _remove(BuildContext context, WidgetRef ref, song, int index) {
    final s = context.s;
    ref.read(favoritesProvider.notifier).remove(song);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(s.t('removed')),
          action: SnackBarAction(
            label: s.t('undo'),
            onPressed: () =>
                ref.read(favoritesProvider.notifier).insertAt(index, song),
          ),
        ),
      );
  }
}
