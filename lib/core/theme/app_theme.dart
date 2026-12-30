import 'package:flutter/material.dart';

/// Apple × Hostinger design tokens matching the approved Easy Pocket prototype.
class EpColors {
  // Primary violet accent
  static const violet = Color(0xFF6D4AFF);
  static const violetDeep = Color(0xFF4E2FD6);
  static const violetLight = Color(0xFF673DE6);
  static const violetSoft = Color(0x266D4AFF);
  static const violetGlow = Color(0x4D6D4AFF);

  // Dark palette (OLED-first)
  static const darkBg = Color(0xFF09090D);
  static const darkCard = Color(0xFF121218);
  static const darkCard2 = Color(0xFF1A1A23);
  static const darkLine = Color(0x14FFFFFF);
  static const darkText = Color(0xFFF5F5F7);
  static const darkMuted = Color(0xFF9898A6);

  // Light palette
  static const lightBg = Color(0xFFF6F6F9);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightCard2 = Color(0xFFEFEEF5);
  static const lightLine = Color(0x140E0E1A);
  static const lightText = Color(0xFF0E0E14);
  static const lightMuted = Color(0xFF666678);

  // Semantic colors
  static const green = Color(0xFF34D399);
  static const greenDark = Color(0xFF15803D);
  static const red = Color(0xFFF87171);
  static const redDark = Color(0xFFDC2626);
  static const amber = Color(0xFFFBBF24);
  static const amberDark = Color(0xFFB45309);
  static const blue = Color(0xFF60A5FA);

  static Color bg(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark ? darkBg : lightBg;
  static Color card(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark ? darkCard : lightCard;
  static Color card2(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark ? darkCard2 : lightCard2;
  static Color line(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark ? darkLine : lightLine;
  static Color text(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark ? darkText : lightText;
  static Color muted(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark ? darkMuted : lightMuted;
  static Color accent(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark ? violet : violetLight;
  static Color incomeColor(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark ? green : greenDark;
  static Color dangerColor(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark ? red : redDark;
  static Color warnColor(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark ? amber : amberDark;
}

class AppTheme {
  static const _fontFamily = 'PlusJakartaSans';

  static ThemeData light() {
    final cs = ColorScheme.fromSeed(
      seedColor: EpColors.violetLight,
      brightness: Brightness.light,
      surface: EpColors.lightCard,
    ).copyWith(
      primary: EpColors.violetLight,
      onPrimary: Colors.white,
      surface: EpColors.lightCard,
      onSurface: EpColors.lightText,
      outline: EpColors.lightLine,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: _fontFamily,
      colorScheme: cs,
      scaffoldBackgroundColor: EpColors.lightBg,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: EpColors.lightText,
        titleTextStyle: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          color: EpColors.lightText,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: EpColors.lightCard,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: EpColors.lightLine),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EpColors.lightCard2,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: EpColors.lightLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: EpColors.violetLight, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: EpColors.violetLight,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: _fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: EpColors.lightCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dividerColor: EpColors.lightLine,
    );
  }

  static ThemeData dark() {
    final cs = ColorScheme.fromSeed(
      seedColor: EpColors.violet,
      brightness: Brightness.dark,
      surface: EpColors.darkCard,
    ).copyWith(
      primary: EpColors.violet,
      onPrimary: Colors.white,
      surface: EpColors.darkCard,
      onSurface: EpColors.darkText,
      outline: EpColors.darkLine,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: _fontFamily,
      colorScheme: cs,
      scaffoldBackgroundColor: EpColors.darkBg,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: EpColors.darkText,
        titleTextStyle: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          color: EpColors.darkText,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: EpColors.darkCard,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: EpColors.darkLine),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EpColors.darkCard2,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: EpColors.darkLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: EpColors.violet, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: EpColors.violet,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: _fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: EpColors.darkCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dividerColor: EpColors.darkLine,
    );
  }
}

/// Convenience helper for tabular figures in currency displays.
TextStyle tabular(TextStyle base) => base.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
