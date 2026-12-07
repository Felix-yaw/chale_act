import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  const AppTheme._();

  static const String displayFont = 'Outfit';
  static const String bodyFont = 'Jakarta';

  static ThemeData build() {
    const baseText = TextStyle(
      fontFamily: bodyFont,
      color: Colors.white,
      package: null,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.obsidian,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.kenteGold,
        secondary: AppColors.adinkraEmerald,
        surface: AppColors.surface,
      ),
      fontFamily: bodyFont,
      textTheme: const TextTheme(
        bodyMedium: baseText,
        bodySmall: baseText,
        titleMedium: TextStyle(fontFamily: displayFont, color: Colors.white),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.elevated,
        hintStyle: const TextStyle(
          fontFamily: bodyFont,
          color: AppColors.slate500,
          fontSize: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
      ),
    );
  }

  static TextStyle display(double size, FontWeight weight, {Color? color}) {
    return TextStyle(
      fontFamily: displayFont,
      fontSize: size,
      fontWeight: weight,
      color: color ?? Colors.white,
      height: 1.25,
      letterSpacing: -0.2,
    );
  }

  static TextStyle body(double size, FontWeight weight, {Color? color}) {
    return TextStyle(
      fontFamily: bodyFont,
      fontSize: size,
      fontWeight: weight,
      color: color ?? Colors.white,
    );
  }
}
