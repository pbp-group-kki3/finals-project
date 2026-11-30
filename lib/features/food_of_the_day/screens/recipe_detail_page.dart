import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/theme/app_colors.dart';
import '../models/meal_of_the_day.dart';
import '../services/food_of_the_day_service.dart';
import '../widgets/nutrition_panel.dart';
import '../widgets/ingredients_panel.dart';
import '../widgets/instructions_panel.dart';
import '../widgets/comment_section.dart';

/// Screen displaying the full recipe, ingredients, nutrition and community discussion matching Figma MB14.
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
          content: Text(result.message ?? (newSavedState ? 'Meal saved!' : 'Meal removed.')),
          backgroundColor: newSavedState ? AppColors.brand : AppColors.textPrimary,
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
        final updated = _currentMeal!.comments.where((c) => c.id != commentId).toList();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        title: Text(
          _currentMeal?.recipe?.title ?? 'Recipe Details',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: AppColors.bgCanvas,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        actions: [
          IconButton(
            icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brand),
                  )
                : Icon(
                    _currentMeal?.isSaved == true ? Icons.bookmark : Icons.bookmark_border,
                    color: _currentMeal?.isSaved == true ? AppColors.accent : AppColors.textPrimary,
                  ),
            tooltip: _currentMeal?.isSaved == true ? 'Remove bookmark' : 'Save meal',
            onPressed: _isSaving ? null : _handleToggleSave,
          ),
        ],
      ),
      body: FutureBuilder<MealOfTheDay>(
        future: _mealFuture,
        initialData: widget.initialMeal,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && _currentMeal == null) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            );
          }

          if (snapshot.hasError && _currentMeal == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
                    const SizedBox(height: 12),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadMeal,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brand,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final meal = _currentMeal ?? snapshot.data!;
          final recipe = meal.recipe;

          return RefreshIndicator(
            color: AppColors.brand,
            onRefresh: () async => _loadMeal(),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Hero Image Card
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: recipe?.image != null && recipe!.image!.isNotEmpty
                        ? Image.network(
                            recipe.image!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => _buildImageFallback(),
                          )
                        : _buildImageFallback(),
                  ),
                ),
                const SizedBox(height: 16),

                // Title & Quick Meta
                Text(
                  recipe?.title ?? 'Featured Recipe',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 12),

                // Quick Stats Chips Row
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    if (recipe?.readyInMinutes != null)
                      _buildDetailBadge(
                        Icons.timer_outlined,
                        '${recipe!.readyInMinutes} min',
                      ),
                    if (recipe?.servings != null)
                      _buildDetailBadge(
                        Icons.people_outline,
                        'Serves ${recipe!.servings}',
                      ),
                    if (recipe?.calories != null)
                      _buildDetailBadge(
                        Icons.local_fire_department_outlined,
                        '${recipe!.calories} kcal',
                      ),
                  ],
                ),

                const SizedBox(height: 20),

                // Save Meal Full-width Button (matching Figma MB14)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isSaving ? null : _handleToggleSave,
                    icon: Icon(
                      meal.isSaved ? Icons.bookmark : Icons.bookmark_border,
                      size: 20,
                      color: meal.isSaved ? AppColors.accent : AppColors.brand,
                    ),
                    label: Text(
                      meal.isSaved ? 'Meal Saved in Profile' : 'Save Meal',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: meal.isSaved ? AppColors.textPrimary : AppColors.brand,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(
                        color: meal.isSaved ? AppColors.accent : AppColors.brand,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Ingredients Panel
                if (recipe != null) IngredientsPanel(recipe: recipe),

                const SizedBox(height: 20),

                // Nutrition Panel
                if (recipe != null) NutritionPanel(recipe: recipe),

                const SizedBox(height: 20),

                // Instructions / Steps Panel
                if (recipe != null) InstructionsPanel(recipe: recipe),

                const SizedBox(height: 24),

                // Community Comments Section (Figma MB14 & MB43)
                CommentSection(
                  comments: meal.comments,
                  onPostComment: _handlePostComment,
                  onDeleteComment: _handleDeleteComment,
                  isSubmitting: _isSubmittingComment,
                ),

                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.brand),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageFallback() {
    return Container(
      color: AppColors.bgSubtle,
      child: const Center(
        child: Icon(Icons.restaurant_menu, size: 56, color: AppColors.textTertiary),
      ),
    );
  }
}
