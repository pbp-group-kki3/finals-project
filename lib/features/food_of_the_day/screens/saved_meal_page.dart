import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_controls.dart';
import '../models/recipe_detail.dart';
import '../models/saved_meal.dart';
import '../services/food_of_the_day_service.dart';
import '../widgets/figma_buttons.dart';
import '../widgets/ingredients_panel.dart';
import '../widgets/instructions_panel.dart';
import '../widgets/meal_favorite_button.dart';
import '../widgets/nutrition_panel.dart';
import '../widgets/remove_meal_sheet.dart';

/// Saved meal view matching Figma `03 — Food of the Day` (`1147:12239 — Saved meal`).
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

  String _buildMetaLine(RecipeDetail snapshot) {
    final parts = <String>[];
    if (snapshot.readyInMinutes != null) {
      parts.add('${snapshot.readyInMinutes} min');
    }
    if (snapshot.servings != null) {
      parts.add('Serves ${snapshot.servings}');
    }
    if (snapshot.calories != null) {
      parts.add('${snapshot.calories} kcal per serving');
    }
    return parts.join('  ·  ');
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.savedMeal.snapshot ??
        RecipeDetail(
          id: widget.savedMeal.recipeId,
          title: widget.savedMeal.recipeTitle,
        );
    final metaLine = _buildMetaLine(snapshot);

    return Theme(
      data: AppTheme.mobile,
      child: LayoutBuilder(
        builder: (context, box) {
          final gutter = AppBreakpoint.fromWidth(box.maxWidth).gutter;
          return Scaffold(
            backgroundColor: AppColors.bgCanvas,
            body: SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(gutter, AppSpacing.backTop, gutter, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: SpoonFeedBack(),
                    ),
                    const SizedBox(height: AppSpacing.inset),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.only(bottom: 32),
                        children: [
                          // Page title row (`1412:20853`): Title + filled green heart
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  widget.savedMeal.recipeTitle,
                                  style: MobileType.page.style(
                                    AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.gap),
                              MealFavoriteButton(
                                isSaved: true,
                                isLoading: _isRemoving,
                                onPressed: _confirmAndRemove,
                                tooltip: 'Remove from saved',
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.gap),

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

                          if (metaLine.isNotEmpty) ...[
                            Text(
                              metaLine,
                              style: MobileType.body.style(
                                AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.gap),
                          ],

                          Text(
                            'Ingredients and nutrition',
                            style: MobileType.section.style(
                              AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.gap),

                          IngredientsPanel(recipe: snapshot),
                          const SizedBox(height: AppSpacing.gap),
                          NutritionPanel(recipe: snapshot),
                          const SizedBox(height: AppSpacing.gap),
                          InstructionsPanel(recipe: snapshot),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
