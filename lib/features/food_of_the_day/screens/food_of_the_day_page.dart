import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/meal_of_the_day.dart';
import '../models/past_meal_item.dart';
import '../services/food_of_the_day_service.dart';
import '../widgets/meal_hero_card.dart';
import '../widgets/figma_buttons.dart';
import 'recipe_detail_page.dart';
import 'past_meals_page.dart';
import 'saved_meals_list_page.dart';

/// Landing screen for Food of the Day matching Figma MB13 (`MB13 — Meal of the Day`).
class FoodOfTheDayPage extends StatefulWidget {
  final VoidCallback? onBrowseRecipes;

  const FoodOfTheDayPage({
    super.key,
    this.onBrowseRecipes,
  });

  @override
  State<FoodOfTheDayPage> createState() => _FoodOfTheDayPageState();
}

class _FoodOfTheDayPageState extends State<FoodOfTheDayPage> {
  late Future<MealListResponse> _mealsFuture;
  MealOfTheDay? _todayMeal;
  List<PastMealItem> _pastMeals = [];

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

  void _navigateToRecipeDetail(MealOfTheDay meal) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeDetailPage(
          mealId: meal.id,
          initialMeal: meal,
        ),
      ),
    ).then((_) => _loadMeals());
  }

  void _navigateToPastMeals() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PastMealsPage(initialPastMeals: _pastMeals),
      ),
    );
  }

  void _navigateToSavedMeals() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SavedMealsListPage(),
      ),
    );
  }

  void _handleBrowseRecipes() {
    if (widget.onBrowseRecipes != null) {
      widget.onBrowseRecipes!();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Open the Plan tab to browse all recipes.'),
          backgroundColor: AppColors.brand,
        ),
      );
    }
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
            return RefreshIndicator(
              color: AppColors.brand,
              onRefresh: () async => _loadMeals(),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(
                    'Meal of the Day',
                    style: AppTypography.h2Serif(color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${snapshot.error}'.replaceFirst('Exception: ', ''),
                    style: AppTypography.body(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  SpoonFeedPrimaryButton(
                    label: 'Retry',
                    onPressed: _loadMeals,
                  ),
                ],
              ),
            );
          }

          final meal = _todayMeal!;

          return RefreshIndicator(
            color: AppColors.brand,
            onRefresh: () async => _loadMeals(),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Meal of the Day',
                  style: AppTypography.h2Serif(color: AppColors.textPrimary),
                ),
                const SizedBox(height: 16),

                RecipePhoto(imageUrl: meal.recipe?.image),
                const SizedBox(height: 16),

                MealFeatureCard(
                  meal: meal,
                  onTap: () => _navigateToRecipeDetail(meal),
                ),
                const SizedBox(height: 16),

                SpoonFeedPrimaryButton(
                  label: 'View recipe',
                  onPressed: () => _navigateToRecipeDetail(meal),
                ),
                const SizedBox(height: 16),

                SpoonFeedSecondaryButton(
                  label: 'Browse recipes',
                  onPressed: _handleBrowseRecipes,
                ),
                const SizedBox(height: 16),

                MobileListItem(
                  title: 'Past meals',
                  detail: 'Explore the featured meal archive.',
                  onTap: _navigateToPastMeals,
                ),
                const SizedBox(height: 16),

                MobileListItem(
                  title: 'Saved meals',
                  detail: 'View your saved recipe snapshots.',
                  onTap: _navigateToSavedMeals,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
