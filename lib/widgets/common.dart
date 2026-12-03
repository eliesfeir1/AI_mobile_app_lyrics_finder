import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_colors.dart';
import '../core/app_theme.dart';
import '../core/strings.dart';
import '../data/models.dart';
import '../state/providers.dart';

/// Screen title in the heading font.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.text, {super.key, this.size = 34});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppFonts.heading(
        TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w700,
          letterSpacing: -1,
          height: 1.1,
          color: context.colors.text,
        ),
        arabic: context.s.isArabic,
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 1,
        color: context.colors.muted,
      ),
    );
  }
}

/// Round 44px icon button used in headers.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: c.surface,
        shape: CircleBorder(side: BorderSide(color: c.border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, size: 22, color: color ?? c.text),
          ),
        ),
      ),
    );
  }
}

/// Pill-shaped text field used for searching.
class PillField extends StatelessWidget {
  const PillField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.controller,
    this.autofocus = false,
    this.height = 58,
    this.highlight = true,
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final bool autofocus;
  final double height;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: height,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(
          color: highlight ? c.accent : c.border,
          width: highlight ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 22, color: c.muted),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: autofocus,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: TextStyle(fontSize: 16, color: c.text),
              cursorColor: c.accent,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: c.muted),
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.accent : Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? c.accent : c.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: selected ? c.onAccent : c.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Two-option (or more) segmented control in a rounded container.
class Segmented extends StatelessWidget {
  const Segmented({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.fontFamily,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                child: Material(
                  color: i == index ? c.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(17),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(17),
                    onTap: () => onChanged(i),
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      child: Text(
                        labels[i],
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: i == index ? c.onAccent : c.text,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Colored circle with the first letter (or the artist photo when we have one).
class AvatarCircle extends StatelessWidget {
  const AvatarCircle({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 52,
  });
  final String name;
  final String? imageUrl;
  final double size;

  static const _tints = [
    Color(0xFFA99BFF),
    Color(0xFF5EEAD4),
    Color(0xFFFFC857),
    Color(0xFFFF8FB1),
    Color(0xFF7DD3FC),
  ];

  @override
  Widget build(BuildContext context) {
    final tint = _tints[name.hashCode.abs() % _tints.length];
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.38,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF14121F),
        ),
      ),
    );
    if (imageUrl == null || imageUrl!.isEmpty) return fallback;
    return ClipOval(
      child: Image.network(
        imageUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : fallback,
      ),
    );
  }
}

/// Avatar that shows the artist photo. When no photo URL is known it looks the
/// artist up on Deezer; while loading (or if none is found) it falls back to
/// the colored letter circle.
class ArtistAvatar extends ConsumerWidget {
  const ArtistAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 52,
    this.lookup = true,
  });

  final String name;
  final String? imageUrl;
  final double size;

  /// Set to false for names that are not real Deezer artists (bundled hymns).
  final bool lookup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    var url = imageUrl;
    if ((url == null || url.isEmpty) && lookup) {
      url = ref.watch(artistImageProvider(name)).value;
    }
    return AvatarCircle(name: name, imageUrl: url, size: size);
  }
}

/// Heart toggle bound to the shared favorites list.
class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({super.key, required this.song, this.size = 24});
  final Song song;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final isFav = ref.watch(favoritesProvider).any((e) => e.key == song.key);
    return Semantics(
      button: true,
      toggled: isFav,
      label: isFav ? context.s.t('removeFav') : context.s.t('addFav'),
      child: IconButton(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        onPressed: () => ref.read(favoritesProvider.notifier).toggle(song),
        icon: Icon(
          isFav ? Icons.favorite : Icons.favorite_border,
          size: size,
          color: isFav ? c.heart : c.muted,
        ),
      ),
    );
  }
}

/// Song row used in search results, artist pages and favorites.
class SongTile extends ConsumerWidget {
  const SongTile({
    super.key,
    required this.song,
    required this.onTap,
    this.showCountry = false,
    this.trailing,
  });

  final Song song;
  final VoidCallback onTap;
  final bool showCountry;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final subtitle = [
      song.artist,
      if (song.worship) context.s.t('worship'),
    ].join(' · ');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 0, 10),
                child: Row(
                  children: [
                    ArtistAvatar(
                      name: song.artist,
                      imageUrl: song.imageUrl,
                      size: 48,
                      lookup: song.hymnId == null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: c.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: c.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          trailing ?? FavoriteButton(song: song),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: c.muted.withValues(alpha: 0.7)),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: c.text,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, height: 1.5, color: c.muted),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return EmptyState(
      icon: Icons.wifi_off_rounded,
      title: context.s.t('error'),
      action: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.accent,
          side: BorderSide(color: c.accent),
          minimumSize: const Size(0, 48),
          shape: const StadiumBorder(),
        ),
        onPressed: onRetry,
        child: Text(context.s.t('tryAgain')),
      ),
    );
  }
}

/// Debounces text input before it is pushed to a provider.
class Debouncer {
  Debouncer(this.delay);
  final Duration delay;
  DateTime _stamp = DateTime.now();

  Future<void> run(void Function() action) async {
    final mine = _stamp = DateTime.now();
    await Future<void>.delayed(delay);
    if (mine == _stamp) action();
  }
}
