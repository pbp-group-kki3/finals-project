import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../models/recipe_detail.dart';

/// Nutrition panel matching Figma `Reference For Mobile` (`1147:11223` / `1147:12274`).
class NutritionPanel extends StatelessWidget {
  final RecipeDetail recipe;

  const NutritionPanel({super.key, required this.recipe});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.bgCanvas,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nutrition per serving',
            style: MobileType.control.style(AppColors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.gap),
          if (recipe.keyNutrients.isNotEmpty)
            ...recipe.keyNutrients.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.gap),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        style: MobileType.body.style(AppColors.textMuted),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.gap),
                    Text(
                      item.display,
                      style: MobileType.control.style(AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
            )
          else if (recipe.calories != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.gap),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Calories',
                      style: MobileType.body.style(AppColors.textMuted),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.gap),
                  Text(
                    '${recipe.calories} kcal',
                    style: MobileType.control.style(AppColors.textPrimary),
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
                  style: MobileType.metadata.style(AppColors.textTertiary),
                ),
              ),
            )
          else
            Text(
              'Additional nutrition details are not available in this saved recipe.',
              style: MobileType.metadata.style(AppColors.textTertiary),
            ),
        ],
      ),
    );
  }
}
