import 'package:flutter/material.dart';

/// TAJWEED design system — Phase 1.
///
/// Palette (owner-approved 2026-11-29). White and cream dominate; the
/// pink and orange are accents only, never backgrounds for large areas.
/// No loud pink, no heavy gradients, no heavy shadows, no 3D icons:
/// flat linear icons only (see app_icons.dart), generous white space.
class AppColors {
  static const white = Color(0xFFFFFFFF);
  static const cream = Color(0xFFFAF6EF);
  static const palePink = Color(0xFFFDF0F2);
  static const darkBlue = Color(0xFF16324F);
  static const paleOrange = Color(0xFFFFF3E6);
  static const mutedGrey = Color(0xFF6B7280);
  static const border = Color(0xFFE8E2D6);
  static const ink = Color(0xFF1F2937);
  static const success = Color(0xFF2F6B4F);
  static const warning = Color(0xFF9A6B1F);
  static const error = Color(0xFF9B2C2C);
  // Confidence colours: confirmed = dark blue, probable = warm amber
  // (never red), needs-review = muted grey. Doubt is never shown red.
  static const probable = Color(0xFF8A6D1B);
}

class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double radius = 14;
}

class AppTheme {
  static ThemeData get light {
    const textTheme = TextTheme(
      displayLarge: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: AppColors.darkBlue,
      ),
      headlineMedium: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.darkBlue,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.darkBlue,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 1.7, color: AppColors.ink),
      bodyMedium: TextStyle(fontSize: 14, height: 1.7, color: AppColors.ink),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 1.6,
        color: AppColors.mutedGrey,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.white,
      ),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.white,
      colorScheme: const ColorScheme.light(
        primary: AppColors.darkBlue,
        secondary: AppColors.darkBlue,
        surface: AppColors.white,
        surfaceContainerHighest: AppColors.cream,
        onSurface: AppColors.ink,
      ),
      textTheme: textTheme,
      fontFamily: 'Amiri',
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.darkBlue,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'Amiri',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.darkBlue,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cream,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          side: const BorderSide(color: AppColors.border),
        ),
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.darkBlue,
          foregroundColor: AppColors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkBlue,
          side: const BorderSide(color: AppColors.darkBlue),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColors.white,
        indicatorColor: AppColors.palePink,
        labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 11)),
      ),
      dividerColor: AppColors.border,
    );
  }

  /// Dark mode: same structure, deep navy surfaces; the Quran text
  /// itself stays high-contrast. Kept intentionally restrained.
  static ThemeData get dark {
    return light.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF101B29),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFFBFD3E6),
        surface: Color(0xFF16273A),
        surfaceContainerHighest: Color(0xFF1D3247),
        onSurface: Color(0xFFF3EFE6),
      ),
    );
  }
}

/// Quran text style: Amiri (Uthmani-capable), generous line height.
class QuranTextStyle {
  static TextStyle of(double fontSize, {Color? color, bool night = false}) {
    return TextStyle(
      fontFamily: 'Amiri',
      fontSize: fontSize,
      height: 2.1,
      color: color ?? (night ? const Color(0xFFF3EFE6) : AppColors.ink),
    );
  }
}
