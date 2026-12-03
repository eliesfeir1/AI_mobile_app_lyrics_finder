import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Builds the light and dark themes. Fonts: Inter (Latin), Cairo (Arabic),
/// Space Grotesk for headings. Set [AppFonts.enabled] to false in tests so no
/// network font fetching is attempted.
class AppFonts {
  static bool enabled = true;

  static TextStyle heading(TextStyle base, {bool arabic = false}) {
    if (!enabled) return base;
    return arabic
        ? GoogleFonts.cairo(textStyle: base)
        : GoogleFonts.spaceGrotesk(textStyle: base);
  }
}

class AppTheme {
  static ThemeData build(Brightness brightness, {required bool arabic}) {
    final c = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
    final base = ThemeData(brightness: brightness, useMaterial3: true);
    var text = base.textTheme.apply(bodyColor: c.text, displayColor: c.text);
    if (AppFonts.enabled) {
      text = arabic
          ? GoogleFonts.cairoTextTheme(text)
          : GoogleFonts.interTextTheme(text);
    }
    final scheme =
        ColorScheme.fromSeed(
          seedColor: c.accent,
          brightness: brightness,
        ).copyWith(
          primary: c.accent,
          onPrimary: c.onAccent,
          surface: c.surface,
          onSurface: c.text,
          error: c.danger,
        );
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      textTheme: text,
      extensions: [c],
      dividerColor: c.border,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.surface2,
        contentTextStyle: TextStyle(color: c.text),
        actionTextColor: c.accent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }
}
