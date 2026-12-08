import 'package:flutter/material.dart';

/// SpoonFeed design system color tokens matching Figma CSS variables & tokens.css.
class AppColors {
  AppColors._();

  // Backgrounds
  static const Color bgCanvas = Color(0xFFF7F5EE);
  static const Color bgSurface = Color(0xFFFFFFFF);
  static const Color bgSubtle = Color(0xFFEEF0F4);
  static const Color bgMuted = Color(0xFFE2E5EC);

  // Brand Palette
  static const Color brand = Color(0xFF447241);
  static const Color brandHover = Color(0xFF395F37);
  static const Color brandSubtle = Color(0xFFF0F6EF);
  static const Color brandLight = Color(0xFFDCEADB);

  // Feature Hero (Meal of the Day dark green block & header)
  static const Color bgFeature = Color(0xFF1F3527);
  static const Color textOnFeature = Color(0xFFF5EFE0);
  static const Color textOnFeatureMuted = Color(0xFFAFC2A6);
  static const Color textFeatureAccent = Color(0xFFC9A45C);

  // Accent & Status
  static const Color accent = Color(0xFFF59E0B);
  static const Color warning = Color(0xFFD97706);
  static const Color destructiveFill = Color(0xFFEF4444);
  static const Color navSelected = textPrimary;
  static const Color navUnselected = textOnBrand;
  static const Color success = Color(0xFF16A34A);
  static const Color successSubtle = Color(0xFFE7F9EF);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSubtle = Color(0xFFFDECEC);

  // Text
  static const Color textPrimary = Color(0xFF14161B);
  static const Color textSecondary = Color(
    0xFF4B5361,
  ); // Figma --text/secondary
  static const Color textMuted = Color(
    0xFF6B7280,
  ); // Figma --color-text-secondary
  static const Color textTertiary = Color(0xFF9AA1B1);
  static const Color textBrand = Color(0xFF447241);
  static const Color textOnBrand = Color(0xFFFFFFFF);

  // Borders
  static const Color borderSubtle = Color(0xFFEEF0F4);
  static const Color borderDefault = Color(0xFFE2E5EC);
  static const Color borderStrong = Color(0xFFCBD0DA);
  static const Color borderBrand = Color(0xFF5C8756);
}
