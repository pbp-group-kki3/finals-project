import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_controls.dart';
import '../models/meal_of_the_day.dart';
import '../services/food_of_the_day_service.dart';
import '../widgets/comment_section.dart';
import '../widgets/figma_buttons.dart';
import '../widgets/ingredients_panel.dart';
import '../widgets/instructions_panel.dart';
import '../widgets/meal_favorite_button.dart';
import '../widgets/nutrition_panel.dart';

/// Recipe detail & inline discussion matching Figma `03 — Food of the Day` (`1147:11196`).
class RecipeDetailPage extends StatefulWidget {
  final int mealId;
  final MealOfTheDay? initialMeal;

  const RecipeDetailPage({
    super.key,
    required this.mealId,
    this.initialMeal,
  });

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  late Future<MealOfTheDay> _mealFuture;
  MealOfTheDay? _currentMeal;
  bool _isSaving = false;
  bool _isSubmittingComment = false;

  @override
  void initState() {
    super.initState();
    _currentMeal = widget.initialMeal;
    _loadMeal();
  }

  void _loadMeal() {
    final request = context.read<CookieRequest>();
    final service = FoodOfTheDayService(request);
    setState(() {
      _mealFuture = service.fetchMealDetail(widget.mealId).then((result) {
        if (result.success && result.data != null) {
          _currentMeal = result.data;
          return result.data!;
        }
        throw Exception(result.message ?? 'Failed to load meal details.');
      });
    });
  }

  Future<void> _handleToggleSave() async {
    if (_currentMeal == null || _isSaving) return;
    setState(() => _isSaving = true);

    final request = context.read<CookieRequest>();
    final service = FoodOfTheDayService(request);
    final result = await service.toggleSaveMeal(
      _currentMeal!.id,
      recipeTitle: _currentMeal!.recipe?.title,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (result.success && result.data != null) {
      final newSavedState = result.data!;
      setState(() {
        _currentMeal = _currentMeal!.copyWith(isSaved: newSavedState);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.message ?? (newSavedState ? 'Meal saved!' : 'Meal removed.'),
          ),
          backgroundColor:
              newSavedState ? AppColors.brand : AppColors.textPrimary,
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message ?? 'Please log in to save meals.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _handlePostComment(String text) async {
    if (_currentMeal == null || _isSubmittingComment) return;
    setState(() => _isSubmittingComment = true);

    final request = context.read<CookieRequest>();
    final service = FoodOfTheDayService(request);
    final result = await service.postComment(_currentMeal!.id, text);

    if (!mounted) return;
    setState(() => _isSubmittingComment = false);

    if (result.success && result.data != null) {
      final newComment = result.data!;
      setState(() {
        final updated = List.of(_currentMeal!.comments)..insert(0, newComment);
        _currentMeal = _currentMeal!.copyWith(comments: updated);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comment posted!'),
          backgroundColor: AppColors.brand,
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      throw Exception(result.message ?? 'Failed to post comment.');
    }
  }

  Future<void> _handleDeleteComment(int commentId) async {
    final request = context.read<CookieRequest>();
    final service = FoodOfTheDayService(request);
    final result = await service.deleteComment(commentId);

    if (!mounted) return;
    if (result.success) {
      setState(() {
        final updated = _currentMeal!.comments
            .where((c) => c.id != commentId)
            .toList();
        _currentMeal = _currentMeal!.copyWith(comments: updated);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comment deleted.'),
          backgroundColor: AppColors.textPrimary,
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message ?? 'Failed to delete comment.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  String _buildMetaLine(MealOfTheDay meal) {
    final recipe = meal.recipe;
    if (recipe == null) {
      return meal.errorMessage ??
          'Recipe details from Spoonacular are unavailable.';
    }
    final parts = <String>[];
    if (recipe.readyInMinutes != null) {
      parts.add('${recipe.readyInMinutes} min');
    }
    if (recipe.servings != null) {
      parts.add('Serves ${recipe.servings}');
    }
    if (recipe.calories != null) {
      parts.add('${recipe.calories} kcal per serving');
    }
    return parts.join('  ·  ');
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.mobile,
      child: LayoutBuilder(
        builder: (context, box) {
          final gutter = AppBreakpoint.fromWidth(box.maxWidth).gutter;
          final title = _currentMeal?.recipe?.title ?? 'Featured meal';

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
                      child: FutureBuilder<MealOfTheDay>(
                        future: _mealFuture,
                        initialData: widget.initialMeal,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                                  ConnectionState.waiting &&
                              _currentMeal == null) {
                            return const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.brand,
                              ),
                            );
                          }

                          if (snapshot.hasError && _currentMeal == null) {
                            return ListView(
                              padding: const EdgeInsets.only(bottom: 32),
                              children: [
                                Text(
                                  title,
                                  style: MobileType.page.style(
                                    AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.gap),
                                Text(
                                  '${snapshot.error}'.replaceFirst(
                                    'Exception: ',
                                    '',
                                  ),
                                  style: MobileType.body.style(
                                    AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.gap),
                                SpoonFeedPrimaryButton(
                                  label: 'Retry',
                                  onPressed: _loadMeal,
                                ),
                              ],
                            );
                          }

                          final meal = _currentMeal ?? snapshot.data!;
                          final recipe = meal.recipe;
                          final metaLine = _buildMetaLine(meal);

                          return RefreshIndicator(
                            color: AppColors.brand,
                            onRefresh: () async => _loadMeal(),
                            child: ListView(
                              padding: const EdgeInsets.only(bottom: 32),
                              children: [
                                // Page title row (`1412:20815`): Title + circular heart
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        recipe?.title ?? 'Featured meal',
                                        style: MobileType.page.style(
                                          AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.gap),
                                    MealFavoriteButton(
                                      isSaved: meal.isSaved,
                                      isLoading: _isSaving,
                                      onPressed: _handleToggleSave,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.gap),

                                RecipePhoto(
                                  imageUrl: recipe?.image,
                                  label: recipe?.title ?? 'Featured meal',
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

                                if (recipe != null) ...[
                                  Text(
                                    'Ingredients and nutrition',
                                    style: MobileType.section.style(
                                      AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.gap),

                                  IngredientsPanel(recipe: recipe),
                                  const SizedBox(height: AppSpacing.gap),

                                  NutritionPanel(recipe: recipe),
                                  const SizedBox(height: AppSpacing.gap),

                                  InstructionsPanel(recipe: recipe),
                                  const SizedBox(height: AppSpacing.gap),
                                ],

                                CommentSection(
                                  comments: meal.comments,
                                  onPostComment: _handlePostComment,
                                  onDeleteComment: _handleDeleteComment,
                                  isSubmitting: _isSubmittingComment,
                                ),
                              ],
                            ),
                          );
                        },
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
