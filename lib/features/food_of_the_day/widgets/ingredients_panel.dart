import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/recipe_detail.dart';

/// Ingredients panel matching Figma MB14 & MB48 (`Panel / Ingredients`).
class IngredientsPanel extends StatelessWidget {
  final RecipeDetail recipe;

  const IngredientsPanel({super.key, required this.recipe});

  @override
  Widget build(BuildContext context) {
    final title = recipe.servings != null
        ? 'Ingredients (serves ${recipe.servings})'
        : 'Ingredients';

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
            title,
            style: AppTypography.title(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          if (recipe.ingredients.isNotEmpty)
            ...recipe.ingredients.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '•  $item',
                  style: AppTypography.bodySmall(color: AppColors.textMuted),
                ),
              ),
            )
          else
            Text(
              'Ingredient breakdown is not available for this recipe.',
              style: AppTypography.bodySmall(color: AppColors.textMuted),
            ),
        ],
      ),
    );
  }
}
