import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../models/meal_of_the_day.dart';

/// Hero card for the featured Meal of the Day matching Figma MB13.
class MealHeroCard extends StatelessWidget {
  final MealOfTheDay meal;
  final VoidCallback onViewRecipe;
  final VoidCallback? onToggleSave;
  final VoidCallback? onViewPastMeals;
  final bool isSaving;

  const MealHeroCard({
    super.key,
    required this.meal,
    required this.onViewRecipe,
    this.onToggleSave,
    this.onViewPastMeals,
    this.isSaving = false,
  });

  @override
  Widget build(BuildContext context) {
    final recipe = meal.recipe;
    final formattedDate = _formatHeaderDate(meal.date);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.bgFeature,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Recipe Image with Badge overlay
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: recipe?.image != null && recipe!.image!.isNotEmpty
                      ? Image.network(
                          recipe.image!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _buildImageFallback(),
                        )
                      : _buildImageFallback(),
                ),
              ),
              Positioned(
                top: 14,
                left: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.bgFeature.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.textFeatureAccent.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    formattedDate,
                    style: const TextStyle(
                      color: AppColors.textFeatureAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
              if (onToggleSave != null)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: isSaving ? null : onToggleSave,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                        ),
                        child: isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                meal.isSaved ? Icons.bookmark : Icons.bookmark_border,
                                color: meal.isSaved ? AppColors.accent : Colors.white,
                                size: 22,
                              ),
                      ),
                    ),
                  ),
                ),
            ],
          ),

          // Content body
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MEAL OF THE DAY',
                  style: TextStyle(
                    color: AppColors.textFeatureAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  recipe?.title ?? 'Featured Meal',
                  style: const TextStyle(
                    color: AppColors.textOnFeature,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 10),

                // Quick stats chips
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    if (recipe?.readyInMinutes != null)
                      _buildMetaChip(Icons.timer_outlined, '${recipe!.readyInMinutes} min'),
                    if (recipe?.servings != null)
                      _buildMetaChip(Icons.people_outline, 'Serves ${recipe!.servings}'),
                    if (recipe?.calories != null)
                      _buildMetaChip(Icons.local_fire_department_outlined, '${recipe!.calories} kcal'),
                  ],
                ),

                const SizedBox(height: 20),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: onViewRecipe,
                        icon: const Icon(Icons.menu_book, size: 18),
                        label: const Text('View Recipe'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brand,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    if (onViewPastMeals != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onViewPastMeals,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textOnFeature,
                            side: const BorderSide(color: AppColors.textOnFeatureMuted),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Past Meals',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.textOnFeatureMuted),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            color: AppColors.textOnFeatureMuted,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildImageFallback() {
    return Container(
      color: const Color(0xFF2B4734),
      child: const Center(
        child: Icon(
          Icons.restaurant_menu,
          color: AppColors.textOnFeatureMuted,
          size: 48,
        ),
      ),
    );
  }

  String _formatHeaderDate(String rawDate) {
    try {
      final parsed = DateTime.parse(rawDate);
      const months = [
        'JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE',
        'JULY', 'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER'
      ];
      const days = [
        'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY'
      ];
      final dayName = days[parsed.weekday - 1];
      final monthName = months[parsed.month - 1];
      return '$dayName, ${parsed.day} $monthName';
    } catch (_) {
      return rawDate.toUpperCase();
    }
  }
}
