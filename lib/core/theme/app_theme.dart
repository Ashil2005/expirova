import 'package:flutter/material.dart';

/// Centralizes Material 3 design tokens so every feature shares one visual language.
final class AppTheme {
  /// Seed color used where Android dynamic color is unavailable.
  static const Color seedColor = Color(0xFF006E5B);

  /// Builds the light theme, preferring the platform scheme when available.
  static ThemeData light(
    ColorScheme? dynamicScheme, {
    bool highContrast = false,
  }) {
    final ColorScheme colorScheme =
        dynamicScheme ??
        ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.light,
        );
    return _build(colorScheme, highContrast: highContrast);
  }

  /// Builds the dark theme, preferring the platform scheme when available.
  static ThemeData dark(
    ColorScheme? dynamicScheme, {
    bool highContrast = false,
  }) {
    final ColorScheme colorScheme =
        dynamicScheme ??
        ColorScheme.fromSeed(seedColor: seedColor, brightness: Brightness.dark);
    return _build(colorScheme, highContrast: highContrast);
  }

  static ThemeData _build(
    ColorScheme colorScheme, {
    required bool highContrast,
  }) {
    final ColorScheme effectiveScheme = highContrast
        ? colorScheme.copyWith(
            outline: colorScheme.onSurface,
            outlineVariant: colorScheme.onSurface,
            onSurfaceVariant: colorScheme.onSurface,
          )
        : colorScheme;
    return ThemeData(
      useMaterial3: true,
      colorScheme: effectiveScheme,
      scaffoldBackgroundColor: effectiveScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: effectiveScheme.surface,
        foregroundColor: effectiveScheme.onSurface,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      cardTheme: CardThemeData(
        elevation: highContrast ? 1 : 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: effectiveScheme.outlineVariant,
            width: highContrast ? 2 : 1,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        indicatorColor: effectiveScheme.secondaryContainer,
        labelTextStyle: WidgetStatePropertyAll<TextStyle>(
          TextStyle(color: effectiveScheme.onSurface),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
