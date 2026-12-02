import 'package:flutter/material.dart';

/// Semantic colors (see DESIGN_SYSTEM.md). Each color has one meaning:
/// mint = action / good, blue = savings, purple = investments,
/// red = expense / debt / error, amber = warning.
class FwColors {
  FwColors._();

  static const bg = Color(0xFF14161F);
  static const surface = Color(0xFF1E2432);
  static const surfaceHigh = Color(0xFF2A3142);
  static const outline = Color(0xFF3A3F50);

  static const accent = Color(0xFF4ECDC4);
  static const positive = Color(0xFF2ECC71);
  static const negative = Color(0xFFFF6B6B);
  static const warning = Color(0xFFFFB84D);
  static const savings = Color(0xFF4A9FFF);
  static const invest = Color(0xFFB084CC);
  static const assets = Color(0xFFFF8C42);

  static const textMuted = Color(0xFF9CA3AF);
  static const textDisabled = Color(0xFF6B7280);
}

/// Radii: 8 small (chips, inputs), 12 buttons and cards, 20 sheets.
class FwRadius {
  FwRadius._();
  static const small = 8.0;
  static const medium = 12.0;
  static const large = 20.0;
}

ThemeData buildFwTheme() {
  const scheme = ColorScheme.dark(
    primary: FwColors.accent,
    onPrimary: FwColors.bg,
    secondary: FwColors.accent,
    onSecondary: FwColors.bg,
    surface: FwColors.surface,
    onSurface: Colors.white,
    error: FwColors.negative,
    onError: Colors.white,
    outline: FwColors.outline,
  );
  final mediumShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(FwRadius.medium),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: FwColors.bg,
    canvasColor: FwColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: FwColors.surface,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    cardTheme: CardThemeData(color: FwColors.surface, shape: mediumShape),
    dialogTheme: DialogThemeData(
      backgroundColor: FwColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(FwRadius.large),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: FwColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(FwRadius.large)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: FwColors.surfaceHigh,
      contentTextStyle: const TextStyle(color: Colors.white),
      actionTextColor: FwColors.accent,
      shape: mediumShape,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: FwColors.accent,
      foregroundColor: FwColors.bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: FwColors.accent,
        foregroundColor: FwColors.bg,
        minimumSize: const Size(64, 48),
        shape: mediumShape,
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: FwColors.accent,
        foregroundColor: FwColors.bg,
        elevation: 0,
        minimumSize: const Size(64, 48),
        shape: mediumShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: FwColors.accent,
        side: const BorderSide(color: FwColors.outline),
        minimumSize: const Size(64, 48),
        shape: mediumShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: FwColors.accent),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: FwColors.surfaceHigh,
      labelStyle: const TextStyle(color: FwColors.textMuted),
      hintStyle: const TextStyle(color: FwColors.textDisabled),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(FwRadius.small),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(FwRadius.small),
        borderSide: const BorderSide(color: FwColors.accent),
      ),
    ),
    progressIndicatorTheme:
        const ProgressIndicatorThemeData(color: FwColors.accent),
    dividerColor: FwColors.surfaceHigh,
  );
}
