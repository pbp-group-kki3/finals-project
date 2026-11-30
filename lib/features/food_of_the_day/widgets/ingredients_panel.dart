import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../models/recipe_detail.dart';

/// Ingredients panel matching Figma MB14.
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
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderDefault),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          if (recipe.ingredients.isNotEmpty)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recipe.ingredients.length,
              separatorBuilder: (context, index) => const Divider(
                color: AppColors.borderSubtle,
                height: 16,
              ),
              itemBuilder: (context, index) {
                final item = recipe.ingredients[index];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.brand,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                );
              },
            )
          else
            const Text(
              'Ingredient breakdown is not available for this recipe.',
              style: TextStyle(fontSize: 14, color: AppColors.textTertiary),
            ),
        ],
      ),
    );
  }
}
