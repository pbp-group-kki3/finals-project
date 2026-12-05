import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/recipe_detail.dart';
import '../models/saved_meal.dart';
import '../services/food_of_the_day_service.dart';
import '../widgets/spoonfeed_header.dart';
import '../widgets/figma_buttons.dart';
import '../widgets/ingredients_panel.dart';
import '../widgets/nutrition_panel.dart';
import '../widgets/instructions_panel.dart';

/// Saved meal snapshot view matching Figma MB48 (`MB48 — Saved meal`).
class SavedMealPage extends StatefulWidget {
  final SavedMeal savedMeal;

  const SavedMealPage({
    super.key,
    required this.savedMeal,
  });

  @override
  State<SavedMealPage> createState() => _SavedMealPageState();
}

class _SavedMealPageState extends State<SavedMealPage> {
  bool _isRemoving = false;

  Future<void> _handleRemove() async {
    final mealId = widget.savedMeal.mealId;
    if (mealId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot remove an archived snapshot without a linked meal.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() => _isRemoving = true);
    final request = context.read<CookieRequest>();
    final service = FoodOfTheDayService(request);
    final result = await service.toggleSaveMeal(mealId);

    if (!mounted) return;
    setState(() => _isRemoving = false);

    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message ?? 'Meal removed from saved.'),
          backgroundColor: AppColors.textPrimary,
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message ?? 'Failed to remove saved meal.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.savedMeal.snapshot ??
        RecipeDetail(
          id: widget.savedMeal.recipeId,
          title: widget.savedMeal.recipeTitle,
        );

    final readyText = snapshot.readyInMinutes != null ? '${snapshot.readyInMinutes} min' : '—';
    final servesText = snapshot.servings != null ? '${snapshot.servings}' : '—';
    final caloriesText = snapshot.calories != null ? '${snapshot.calories} kcal' : '—';
    final healthText = snapshot.healthScore != null
        ? '${snapshot.healthScore!.round()} / 100'
        : '—';

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: const SpoonFeedHeader(),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            widget.savedMeal.recipeTitle,
            style: AppTypography.h2Serif(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 16),
          Text(
            'SAVED MEAL',
            style: AppTypography.overline(color: AppColors.textBrand),
          ),
          const SizedBox(height: 16),
          RecipePhoto(imageUrl: snapshot.image),
          const SizedBox(height: 16),

          // Quick facts 2x2 grid matching Figma MB48 (`Quick facts`)
          Row(
            children: [
              Expanded(child: _QuickFactTile(label: 'Ready in', value: readyText)),
              const SizedBox(width: 12),
              Expanded(child: _QuickFactTile(label: 'Serves', value: servesText)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _QuickFactTile(label: 'Calories', value: caloriesText)),
              const SizedBox(width: 12),
              Expanded(child: _QuickFactTile(label: 'Health score', value: healthText)),
            ],
          ),
          const SizedBox(height: 16),

          IngredientsPanel(recipe: snapshot),
          const SizedBox(height: 16),
          NutritionPanel(recipe: snapshot),
          const SizedBox(height: 16),
          InstructionsPanel(recipe: snapshot),
          const SizedBox(height: 16),

          SpoonFeedSecondaryButton(
            label: 'Back to saved',
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 16),
          SpoonFeedSecondaryButton(
            label: 'Remove from saved',
            isLoading: _isRemoving,
            onPressed: _handleRemove,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _QuickFactTile extends StatelessWidget {
  final String label;
  final String value;

  const _QuickFactTile({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgCanvas,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.caption(color: AppColors.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.h3(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}
