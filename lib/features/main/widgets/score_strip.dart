import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_type.dart';
import '../models/product.dart';
import 'grade_style.dart';

/// Four equal tiles: SpoonFeed grade, Nutri-Score, Green-Score and NOVA.
class ScoreStrip extends StatelessWidget {
  const ScoreStrip({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          Expanded(
            child: _Tile(
              label: 'Grade',
              value: product.grade,
              fill: gradeFill(product.grade),
              textColor: gradeText(product.grade),
              labelOpacity: 0.85,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: _Tile(label: 'Nutri', value: product.nutriScore)),
          const SizedBox(width: 8),
          Expanded(child: _Tile(label: 'Green', value: product.greenScore)),
          const SizedBox(width: 8),
          Expanded(child: _Tile(label: 'NOVA', value: product.nova)),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.value,
    this.fill = AppColors.bgSubtle,
    this.textColor = AppColors.textPrimary,
    this.labelOpacity = 1,
  });

  final String label, value;
  final Color fill, textColor;
  final double labelOpacity;

  @override
  Widget build(BuildContext context) {
    // The plain tiles use the muted label color from Figma; the grade tile
    // reuses its own text color at 85% opacity.
    final labelColor = labelOpacity < 1
        ? textColor.withValues(alpha: labelOpacity)
        : AppColors.textSecondary;
    return Semantics(
      label: '$label $value',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: MobileType.metadata.style(labelColor)),
            const SizedBox(height: 4),
            // 15/20 bold from Figma (between the section and title roles).
            Text(
              value,
              style: MobileType.section.style(textColor),
            ),
          ],
        ),
      ),
    );
  }
}
