import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../models/recipe_detail.dart';

/// Ingredients panel matching Figma `Reference For Mobile` (`1147:11210` / `1147:12261`).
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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.bgCanvas,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: MobileType.control.style(AppColors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.gap),
          if (recipe.ingredients.isNotEmpty)
            ...recipe.ingredients.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.gap),
                child: Text(
                  '•  $item',
                  style: MobileType.body.style(AppColors.textMuted),
                ),
              ),
            )
          else
            Text(
              'Ingredient breakdown is not available for this recipe.',
              style: MobileType.body.style(AppColors.textMuted),
            ),
        ],
      ),
    );
  }
}
