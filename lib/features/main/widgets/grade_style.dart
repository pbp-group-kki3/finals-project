import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Grade tile colors. A–E come from the website's tokens.css (--grade-a … e),
/// and B and C match the Figma score strip.
Color gradeFill(String grade) => switch (grade.toUpperCase()) {
  'A' => const Color(0xFF038141),
  'B' => const Color(0xFF85BB2F),
  'C' => const Color(0xFFFECB02),
  'D' => const Color(0xFFEE8100),
  'E' => const Color(0xFFE63E11),
  _ => AppColors.bgSubtle,
};

Color gradeText(String grade) => switch (grade.toUpperCase()) {
  'C' => AppColors.textPrimary,
  'A' || 'B' || 'D' || 'E' => Colors.white,
  _ => AppColors.textPrimary,
};
