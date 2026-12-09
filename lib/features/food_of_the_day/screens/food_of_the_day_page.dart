import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../../../core/widgets/mobile_navigation.dart';
import '../models/meal_of_the_day.dart';
import '../models/past_meal_item.dart';
import '../services/food_of_the_day_service.dart';
import '../widgets/figma_buttons.dart';
import '../widgets/login_prompt_dialog.dart';
import '../widgets/meal_hero_card.dart';
import 'past_meals_page.dart';
import 'recipe_detail_page.dart';

/// Landing screen matching Figma `03 — Food of the Day` (`1147:11170` & `1421:33821`).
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
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    FoodOfTheDayService.mealStateVersion.addListener(_onMealStateChanged);
    _loadMeals();
  }

  @override
  void dispose() {
    FoodOfTheDayService.mealStateVersion.removeListener(_onMealStateChanged);
    super.dispose();
  }

  void _onMealStateChanged() {
    if (mounted) _loadMeals();
  }

  void _handleBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (context.findAncestorWidgetOfExactType<AppShell>() != null) {
      AppShell.selectPrimary(context, PrimaryDestination.discovery);
    } else {
      Navigator.of(context).maybePop();
    }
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
        throw Exception(
          result.message ?? 'Unable to connect to SpoonFeed server.',
        );
      });
    });
  }

  Future<void> _handleToggleSave() async {
    final meal = _todayMeal;
    if (meal == null || _isSaving) return;
    final request = context.read<CookieRequest>();
    if (!request.loggedIn) {
      final loggedIn = await promptFoodOfTheDayLogin(
        context,
        description: 'Log in to save meals to your collection.',
      );
      if (loggedIn && mounted) _loadMeals();
      return;
    }
    setState(() => _isSaving = true);

    final service = FoodOfTheDayService(request);
    final result = await service.toggleSaveMeal(
      meal.id,
      recipeTitle: meal.recipe?.title,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (result.success && result.data != null) {
      final newSavedState = result.data!;
      setState(() {
        _todayMeal = meal.copyWith(isSaved: newSavedState);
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

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom + 32;

    return Theme(
      data: AppTheme.mobile,
      child: SpoonFeedSecondaryLayout(
        title: 'Meal of the Day',
        onBack: _handleBack,
        child: FutureBuilder<MealListResponse>(
          future: _mealsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                _todayMeal == null) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              );
            }

            if (snapshot.hasError && _todayMeal == null) {
              return RefreshIndicator(
                color: AppColors.brand,
                onRefresh: () async => _loadMeals(),
                child: ListView(
                  padding: EdgeInsets.only(bottom: bottomInset),
                  children: [
                    Text(
                      '${snapshot.error}'.replaceFirst('Exception: ', ''),
                      style: MobileType.body.style(AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.gap),
                    SpoonFeedPrimaryButton(
                      label: 'Retry',
                      onPressed: _loadMeals,
                    ),
                  ],
                ),
              );
            }

            final meal = _todayMeal!;
            final hasRecipe = meal.recipe != null;

            return RefreshIndicator(
              color: AppColors.brand,
              onRefresh: () async => _loadMeals(),
              child: ListView(
                padding: EdgeInsets.only(bottom: bottomInset),
                children: [
                  if (!hasRecipe) ...[
                    const SpoonFeedEmptyState(
                      heading: 'No featured recipe today',
                      description: 'You can still browse the recipe collection.',
                    ),
                    const SizedBox(height: AppSpacing.gap),
                  ] else ...[
                    Stack(
                      children: [
                        RecipePhoto(
                          imageUrl: meal.recipe?.image,
                          label: meal.recipe?.title ?? 'Meal of the Day',
                        ),
                        Positioned(
                          top: AppSpacing.iconGap,
                          right: AppSpacing.iconGap,
                          child: SpoonFeedCollectionButton.favorite(
                            selected: meal.isSaved,
                            label: meal.isSaved ? 'Remove saved meal' : 'Save meal',
                            onPressed: _isSaving ? null : _handleToggleSave,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.gap),

                    MealFeatureCard(
                      meal: meal,
                      onTap: () => _navigateToRecipeDetail(meal),
                    ),
                    const SizedBox(height: AppSpacing.gap),

                    SpoonFeedPrimaryButton(
                      label: 'View recipe',
                      onPressed: () => _navigateToRecipeDetail(meal),
                    ),
                    const SizedBox(height: AppSpacing.gap),
                  ],

                  MobileListItem(
                    title: 'Past meals',
                    detail: 'Explore the featured meal archive.',
                    onTap: _navigateToPastMeals,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
