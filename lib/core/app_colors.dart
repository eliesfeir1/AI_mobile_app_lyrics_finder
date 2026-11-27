import 'package:material_ui/material_ui.dart';

/// Design tokens used across the app (dark and light variants).
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.border,
    required this.text,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.chord,
    required this.heart,
    required this.danger,
  });

  final Color bg;
  final Color surface;
  final Color surface2;
  final Color border;
  final Color text;
  final Color muted;
  final Color accent;
  final Color onAccent;
  final Color chord;
  final Color heart;
  final Color danger;

  static const dark = AppColors(
    bg: Color(0xFF0E0E13),
    surface: Color(0xFF17171F),
    surface2: Color(0xFF20202B),
    border: Color(0x1FFFFFFF),
    text: Color(0xFFF4F3FA),
    muted: Color(0xFFA7A5BC),
    accent: Color(0xFFA99BFF),
    onAccent: Color(0xFF14121F),
    chord: Color(0xFFFFC857),
    heart: Color(0xFFFF5C8A),
    danger: Color(0xFFFF7A70),
  );

  static const light = AppColors(
    bg: Color(0xFFF6F5FB),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFECEAF6),
    border: Color(0x1F14121F),
    text: Color(0xFF14121F),
    muted: Color(0xFF5E5C75),
    accent: Color(0xFF5B3FD9),
    onAccent: Color(0xFFFFFFFF),
    chord: Color(0xFFB45309),
    heart: Color(0xFFE0245E),
    danger: Color(0xFFB42318),
  );

  @override
  AppColors copyWith({
    Color? bg,
    Color? surface,
    Color? surface2,
    Color? border,
    Color? text,
    Color? muted,
    Color? accent,
    Color? onAccent,
    Color? chord,
    Color? heart,
    Color? danger,
  }) {
    return AppColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surface2: surface2 ?? this.surface2,
      border: border ?? this.border,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      chord: chord ?? this.chord,
      heart: heart ?? this.heart,
      danger: danger ?? this.danger,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surface2: l(surface2, other.surface2),
      border: l(border, other.border),
      text: l(text, other.text),
      muted: l(muted, other.muted),
      accent: l(accent, other.accent),
      onAccent: l(onAccent, other.onAccent),
      chord: l(chord, other.chord),
      heart: l(heart, other.heart),
      danger: l(danger, other.danger),
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
