import 'package:flutter/material.dart';

class AppTheme {
  // Calm, modern global fintech palette: deep slate + emerald teal + warm amber accent.
  static const Color primary = Color(0xFF0F766E); // Teal 700
  static const Color primaryLight = Color(0xFF14B8A6); // Teal 500
  static const Color accent = Color(0xFFD97706); // Amber 600
  static const Color danger = Color(0xFFDC2626); // Red 600
  static const Color success = Color(0xFF15803D); // Green 700
  static const Color info = Color(0xFF2563EB); // Blue 600

  static const Color lightBg = Color(0xFFF6F8F9);
  static const Color lightSurface = Colors.white;
  static const Color lightBorder = Color(0xFFE5EAEE);

  static const Color darkBg = Color(0xFF0B1116);
  static const Color darkSurface = Color(0xFF141D25);
  static const Color darkBorder = Color(0xFF23303C);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
      primary: primary,
      secondary: accent,
      error: danger,
      surface: lightSurface,
    );
    return _base(scheme, lightBg, lightSurface, lightBorder);
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primaryLight,
      brightness: Brightness.dark,
      primary: primaryLight,
      secondary: const Color(0xFFF59E0B),
      error: const Color(0xFFF87171),
      surface: darkSurface,
    );
    return _base(scheme, darkBg, darkSurface, darkBorder);
  }

  static ThemeData _base(
    ColorScheme scheme,
    Color scaffoldBg,
    Color cardColor,
    Color borderColor,
  ) {
    final isDark = scheme.brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: borderColor),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
          letterSpacing: -0.3,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF1B2631) : const Color(0xFFF1F5F7),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        indicatorColor: scheme.primary.withValues(alpha: isDark ? 0.22 : 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? scheme.primary
                : scheme.onSurface.withValues(alpha: 0.65),
          );
        }),
        height: 68,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerColor: borderColor,
    );
  }
}
