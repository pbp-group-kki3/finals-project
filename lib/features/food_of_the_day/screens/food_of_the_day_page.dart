import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/theme/app_colors.dart';
import '../models/meal_of_the_day.dart';
import '../models/past_meal_item.dart';
import '../services/food_of_the_day_service.dart';
import '../widgets/meal_hero_card.dart';
import 'recipe_detail_page.dart';
import 'past_meals_page.dart';

/// Landing screen for the Food of the Day module matching Figma MB13.
class FoodOfTheDayPage extends StatefulWidget {
  const FoodOfTheDayPage({super.key});

  @override
  State<FoodOfTheDayPage> createState() => _FoodOfTheDayPageState();
}

class _FoodOfTheDayPageState extends State<FoodOfTheDayPage> {
  late Future<MealListResponse> _mealsFuture;
  MealOfTheDay? _todayMeal;
  List<PastMealItem> _pastMeals = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadMeals();
  }

  void _loadMeals() {
    final request = context.read<CookieRequest>();
    final service = FoodOfTheDayService(request);
    setState(() {
      _mealsFuture = service.fetchTodayAndPastMeals().then((result) {
        if (result.success && result.data != null) {
          _todayMeal = result.data!.today;
          _pastMeals = result.data!.pastMeals;
          return result.data!;
        }
        throw Exception(result.message ?? 'Unable to connect to SpoonFeed server.');
      });
    });
  }

  Future<void> _handleToggleSave() async {
    if (_todayMeal == null || _isSaving) return;
    setState(() => _isSaving = true);

    final request = context.read<CookieRequest>();
    final service = FoodOfTheDayService(request);
    final result = await service.toggleSaveMeal(
      _todayMeal!.id,
      recipeTitle: _todayMeal!.recipe?.title,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (result.success && result.data != null) {
      final newSavedState = result.data!;
      setState(() {
        _todayMeal = _todayMeal!.copyWith(isSaved: newSavedState);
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

  void _navigateToRecipeDetail(MealOfTheDay meal) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeDetailPage(
          mealId: meal.id,
          initialMeal: meal,
        ),
      ),
    ).then((_) {
      // Refresh state when coming back from detail page in case comments or bookmark changed
      _loadMeals();
    });
  }

  void _navigateToPastMeals() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PastMealsPage(initialPastMeals: _pastMeals),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: FutureBuilder<MealListResponse>(
        future: _mealsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && _todayMeal == null) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            );
          }

          if (snapshot.hasError && _todayMeal == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off, size: 56, color: AppColors.danger),
                    const SizedBox(height: 16),
                    const Text(
                      'Could not connect to SpoonFeed',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _loadMeals,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Retry'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brand,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final meal = _todayMeal!;

          return RefreshIndicator(
            color: AppColors.brand,
            onRefresh: () async => _loadMeals(),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Header section
                const Text(
                  'Today on SpoonFeed',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Fresh, curated daily recipe tailored to your nutritional needs.',
                  style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 20),

                // Meal Hero Card (Figma MB13)
                MealHeroCard(
                  meal: meal,
                  onViewRecipe: () => _navigateToRecipeDetail(meal),
                  onToggleSave: _handleToggleSave,
                  onViewPastMeals: _navigateToPastMeals,
                  isSaving: _isSaving,
                ),

                const SizedBox(height: 24),

                // Secondary section: Past meals preview
                if (_pastMeals.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Past Featured Meals',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      TextButton(
                        onPressed: _navigateToPastMeals,
                        style: TextButton.styleFrom(foregroundColor: AppColors.brand),
                        child: const Row(
                          children: [
                            Text('See all', style: TextStyle(fontWeight: FontWeight.w600)),
                            SizedBox(width: 4),
                            Icon(Icons.arrow_forward_ios, size: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  ..._pastMeals.take(3).map((past) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: AppColors.bgSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderDefault),
                      ),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.brandSubtle,
                          child: Icon(Icons.history, color: AppColors.brand, size: 20),
                        ),
                        title: Text(
                          'Featured Meal #${past.id}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                        subtitle: Text(
                          past.date,
                          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                        trailing: const Icon(
                          Icons.arrow_forward_ios,
                          size: 14,
                          color: AppColors.textTertiary,
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RecipeDetailPage(mealId: past.id),
                            ),
                          ).then((_) => _loadMeals());
                        },
                      ),
                    );
                  }),
                ],

                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }
}
