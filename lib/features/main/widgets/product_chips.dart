import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../models/product.dart';

/// Small label under the score strip, such as "Halal".
class ProductTag extends StatelessWidget {
  const ProductTag({super.key, required this.text, this.highlight = false});

  final String text;

  // Highlighted tags use the green success style from Figma.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: highlight ? AppColors.successSubtle : AppColors.bgSubtle,
        borderRadius: BorderRadius.circular(
          highlight ? AppRadius.cell : AppRadius.pill,
        ),
      ),
      child: Text(
        text,
        style: MobileType.metadataStrong.style(
          highlight ? AppColors.success : AppColors.textSecondary,
        ),
      ),
    );
  }
}

class ProductTags extends StatelessWidget {
  const ProductTags({super.key, required this.tags});

  final List<String> tags;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final tag in tags)
        ProductTag(text: tag, highlight: tag.toLowerCase() == 'halal'),
    ],
  );
}

/// One-line fit with the member's diet and allergies (signed in only).
class PreferenceChip extends StatelessWidget {
  const PreferenceChip({super.key, required this.fit});

  final PreferenceFit fit;

  @override
  Widget build(BuildContext context) {
    final (fill, color) = switch (fit.status) {
      FitStatus.fits => (AppColors.successSubtle, AppColors.success),
      FitStatus.conflict => (AppColors.dangerSubtle, AppColors.danger),
      FitStatus.unknown => (AppColors.bgSubtle, AppColors.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppRadius.cell),
      ),
      child: Text(fit.text, style: MobileType.metadata.style(color)),
    );
  }
}
