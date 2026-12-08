import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../models/recipe_detail.dart';
import '../models/saved_meal.dart';
import '../services/food_of_the_day_service.dart';
import '../widgets/figma_buttons.dart';
import '../widgets/ingredients_panel.dart';
import '../widgets/nutrition_panel.dart';
import '../widgets/instructions_panel.dart';
import '../widgets/remove_meal_sheet.dart';

/// Saved meal snapshot view matching Figma `Reference For Mobile` (`1147:12239 — Saved meal`).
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

  Future<void> _confirmAndRemove() async {
    final confirmed = await showRemoveSavedMealSheet(context);
    if (confirmed != true || !mounted) return;
    await _handleRemove();
  }

  Future<void> _handleRemove() async {
    final mealId = widget.savedMeal.mealId;
    if (mealId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Cannot remove an archived snapshot without a linked meal.',
          ),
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

    final readyText = snapshot.readyInMinutes != null
        ? '${snapshot.readyInMinutes} min'
        : '—';
    final servesText = snapshot.servings != null ? '${snapshot.servings}' : '—';
    final caloriesText = snapshot.calories != null
        ? '${snapshot.calories} kcal'
        : '—';
    final healthText = snapshot.healthScore != null
        ? '${snapshot.healthScore!.round()} / 100'
        : '—';

    return Theme(
      data: AppTheme.mobile,
      child: SpoonFeedSecondaryLayout(
        title: widget.savedMeal.recipeTitle,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Text(
              'SAVED MEAL',
              style: MobileType.eyebrow.style(AppColors.textBrand),
            ),
            const SizedBox(height: AppSpacing.gap),
            RecipePhoto(
              imageUrl: snapshot.image,
              label: widget.savedMeal.recipeTitle,
            ),
            const SizedBox(height: AppSpacing.gap),

            ResponsiveGrid(
              minItemWidth: 144,
              spacing: AppSpacing.inset,
              children: [
                _QuickFactTile(label: 'Ready in', value: readyText),
                _QuickFactTile(label: 'Serves', value: servesText),
                _QuickFactTile(label: 'Calories', value: caloriesText),
                _QuickFactTile(label: 'Health score', value: healthText),
              ],
            ),
            const SizedBox(height: AppSpacing.gap),

            IngredientsPanel(recipe: snapshot),
            const SizedBox(height: AppSpacing.gap),
            NutritionPanel(recipe: snapshot),
            const SizedBox(height: AppSpacing.gap),
            InstructionsPanel(recipe: snapshot),
            const SizedBox(height: AppSpacing.gap),

            SpoonFeedSecondaryButton(
              label: 'Back to saved',
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppSpacing.gap),
            SpoonFeedSecondaryButton(
              label: 'Remove from saved',
              isLoading: _isRemoving,
              onPressed: _confirmAndRemove,
            ),
          ],
        ),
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
      padding: const EdgeInsets.all(AppSpacing.section),
      decoration: BoxDecoration(
        color: AppColors.bgCanvas,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: MobileType.metadata.style(AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.micro),
          Text(
            value,
            style: MobileType.section.style(AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}
