import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Typography tokens matching Figma text styles (Young Serif + Inter).
class AppTypography {
  AppTypography._();

  /// SpoonFed/H2 (serif): Young Serif Regular 28px / 36px
  static TextStyle h2Serif({Color color = AppColors.textPrimary}) =>
      GoogleFonts.youngSerif(
        fontSize: 28,
        fontWeight: FontWeight.w400,
        height: 36 / 28,
        color: color,
      );

  /// SpoonFed/H3: Inter Bold 20px / 28px
  static TextStyle h3({Color color = AppColors.textPrimary}) =>
      GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 28 / 20,
        color: color,
      );

  /// SpoonFed/Title: Inter SemiBold 16px / 24px
  static TextStyle title({Color color = AppColors.textPrimary}) =>
      GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 24 / 16,
        color: color,
      );

  /// SpoonFed/Body: Inter Regular 16px / 24px
  static TextStyle body({Color color = AppColors.textSecondary}) =>
      GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 24 / 16,
        color: color,
      );

  /// SpoonFed/Body small: Inter Regular 14px / 20px
  static TextStyle bodySmall({Color color = AppColors.textMuted}) =>
      GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 20 / 14,
        color: color,
      );

  /// Label/Medium & SpoonFed/Label: Inter SemiBold 14px / 20px
  static TextStyle label({Color color = AppColors.textOnBrand}) =>
      GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 20 / 14,
        color: color,
      );

  /// SpoonFed/Overline: Inter Bold 12px / 16px, letterSpacing 0.72
  static TextStyle overline({Color color = AppColors.textBrand}) =>
      GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        height: 16 / 12,
        letterSpacing: 0.72,
        color: color,
      );

  /// SpoonFed/Caption: Inter Medium 12px / 16px
  static TextStyle caption({Color color = AppColors.textMuted}) =>
      GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 16 / 12,
        color: color,
      );

  /// Form input label: Inter SemiBold 12px
  static TextStyle inputLabel({Color color = AppColors.textPrimary}) =>
      GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: color,
      );

  /// Form input text: Inter Regular 15px
  static TextStyle inputText({Color color = AppColors.textPrimary}) =>
      GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: color,
      );
}
