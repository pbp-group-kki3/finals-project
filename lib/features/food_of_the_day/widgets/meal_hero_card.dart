import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../models/meal_of_the_day.dart';

/// Dark green featured meal card matching Figma `Reference For Mobile` (`1147:11177`).
class MealFeatureCard extends StatelessWidget {
  final MealOfTheDay meal;
  final VoidCallback onTap;

  const MealFeatureCard({
    super.key,
    required this.meal,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final recipe = meal.recipe;
    final formattedDate = _formatHeaderDate(meal.date);
    final subtitle = _buildSubtitle();

    return Material(
      color: AppColors.bgFeature,
      borderRadius: BorderRadius.circular(AppRadius.control),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.margin,
            vertical: 10,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formattedDate,
                style: MobileType.eyebrow.style(AppColors.textFeatureAccent),
              ),
              const SizedBox(height: AppSpacing.gap),
              Text(
                recipe?.title ?? 'Featured meal',
                style: MobileType.editorialHeading.style(
                  AppColors.textOnFeature,
                ),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.gap),
                Text(
                  subtitle,
                  style: MobileType.body.style(AppColors.textOnFeatureMuted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _buildSubtitle() {
    final recipe = meal.recipe;
    if (recipe == null) {
      return meal.errorMessage ??
          'Tap to view meal details and community comments.';
    }
    final parts = <String>[];
    if (recipe.readyInMinutes != null) {
      parts.add('${recipe.readyInMinutes} min');
    }
    if (recipe.servings != null) {
      parts.add('Serves ${recipe.servings}');
    }
    if (recipe.calories != null) {
      parts.add('${recipe.calories} kcal');
    }
    if (parts.isNotEmpty) {
      return parts.join('  ·  ');
    }
    if (recipe.ingredients.isNotEmpty) {
      return recipe.ingredients.take(3).join(', ');
    }
    return 'Curated daily recipe from Spoonacular';
  }

  String _formatHeaderDate(String rawDate) {
    try {
      final parsed = DateTime.parse(rawDate);
      const months = [
        'JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE',
        'JULY', 'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER',
      ];
      const days = [
        'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY',
      ];
      final dayName = days[parsed.weekday - 1];
      final monthName = months[parsed.month - 1];
      return '$dayName, ${parsed.day} $monthName';
    } catch (_) {
      return rawDate.toUpperCase();
    }
  }
}
