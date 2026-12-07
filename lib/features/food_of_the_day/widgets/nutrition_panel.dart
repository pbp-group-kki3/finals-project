import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/recipe_detail.dart';

/// Nutrition panel matching Figma MB14 & MB48 (`Panel / Nutrition`).
class NutritionPanel extends StatelessWidget {
  final RecipeDetail recipe;

  const NutritionPanel({super.key, required this.recipe});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgCanvas,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nutrition per serving',
            style: AppTypography.title(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 12),
          if (recipe.keyNutrients.isNotEmpty)
            ...recipe.keyNutrients.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        style: AppTypography.bodySmall(color: AppColors.textMuted),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      item.display,
                      style: AppTypography.label(color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
            )
          else if (recipe.calories != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Calories',
                      style: AppTypography.bodySmall(color: AppColors.textMuted),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${recipe.calories} kcal',
                    style: AppTypography.label(color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
          if (recipe.didYouKnow.isNotEmpty)
            ...recipe.didYouKnow.map(
              (fact) => Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  fact,
                  style: AppTypography.caption(color: AppColors.textTertiary),
                ),
              ),
            )
          else
            Text(
              'Additional nutrition details are not available in this saved recipe.',
              style: AppTypography.caption(color: AppColors.textTertiary),
            ),
        ],
      ),
    );
  }
}
