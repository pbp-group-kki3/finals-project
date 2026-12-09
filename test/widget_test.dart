import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:spoonfed_mobile/main.dart';
import 'package:spoonfed_mobile/core/widgets/app_shell.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_navigation.dart';
import 'package:spoonfed_mobile/features/comparison/screens/comparison_page.dart';
import 'package:spoonfed_mobile/features/main/screens/discover_page.dart';
import 'package:spoonfed_mobile/features/food_of_the_day/models/past_meal_item.dart';
import 'package:spoonfed_mobile/features/food_of_the_day/models/recipe_detail.dart';
import 'package:spoonfed_mobile/features/food_of_the_day/models/saved_meal.dart';
import 'package:spoonfed_mobile/features/food_of_the_day/screens/food_of_the_day_page.dart';
import 'package:spoonfed_mobile/features/food_of_the_day/screens/past_meals_page.dart';
import 'package:spoonfed_mobile/features/food_of_the_day/screens/saved_meal_page.dart';
import 'package:spoonfed_mobile/features/food_of_the_day/widgets/comment_section.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/meal_plan_page.dart';

void main() {
  testWidgets('Shell preserves four primary and two secondary destinations', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    final request = tester.element(find.byType(AppShell)).read<CookieRequest>();
    request.initialized = true;
    request.loggedIn = true;
    for (final tab in PrimaryDestination.values) {
      expect(find.bySemanticsLabel(tab.label), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(tab.label));
      await tester.pump();
      expect(
        tester
            .widget<SpoonFeedFloatingNavBar>(
              find.byType(SpoonFeedFloatingNavBar),
            )
            .selected,
        tab,
      );
    }
    expect(find.byType(Drawer), findsNothing);
    expect(find.byIcon(Icons.menu), findsNothing);
    await tester.tap(find.byIcon(PrimaryDestination.discovery.icon));
    await tester.pump();
    AppShell.openSecondary(
      tester.element(find.byType(DiscoverPage)),
      SecondaryDestination.comparison,
    );
    await tester.pump();
    expect(find.byType(ComparisonPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Discover products'), findsOneWidget);
    AppShell.openSecondary(
      tester.element(find.byType(DiscoverPage)),
      SecondaryDestination.foodOfTheDay,
    );
    await tester.pump();
    expect(find.text('Meal of the Day'), findsOneWidget);
    await tester.tap(find.text('Back'));
    await tester.pump();
    expect(find.text('Discover products'), findsOneWidget);
    AppShell.openSecondary(
      tester.element(find.byType(DiscoverPage)),
      SecondaryDestination.foodOfTheDay,
    );
    await tester.pump();
    tester
        .widget<FoodOfTheDayPage>(find.byType(FoodOfTheDayPage))
        .onBrowseRecipes!();
    await tester.pump();
    expect(find.byType(MealPlanPage), findsOneWidget);
  });

  testWidgets(
    'guests stay in Discovery when opening Meal Plan or the daily recipe',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      final request = tester
          .element(find.byType(AppShell))
          .read<CookieRequest>();
      request.initialized = true;
      request.loggedIn = false;

      await tester.tap(
        find.bySemanticsLabel(PrimaryDestination.mealPlan.label),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Log in to open Meal Plan.'), findsOneWidget);
      expect(find.byType(MealPlanPage, skipOffstage: false), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      AppShell.openSecondary(
        tester.element(find.byType(DiscoverPage)),
        SecondaryDestination.foodOfTheDay,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Log in to see the full recipe.'), findsOneWidget);
      expect(find.byType(FoodOfTheDayPage, skipOffstage: false), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(DiscoverPage), findsOneWidget);
    },
  );

  testWidgets('CommentSection renders inline composer and empty state card', (
    tester,
  ) async {
    String? posted;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: CommentSection(
              comments: const [],
              onPostComment: (text) async {
                posted = text;
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('Comments'), findsOneWidget);
    expect(find.text('Share your thoughts…'), findsOneWidget);
    expect(find.text('Post'), findsOneWidget);
    expect(find.text('No comments yet'), findsOneWidget);
    expect(find.text('Share a thought about this recipe.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Great pasta!');
    await tester.pump();
    await tester.tap(find.text('Post'));
    await tester.pump();
    expect(posted, 'Great pasta!');
  });

  testWidgets('PastMealsPage renders shared SpoonFeedEmptyState when empty', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PastMealsPage(initialPastMeals: []),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No past meals yet'), findsOneWidget);
    expect(
      find.text('Featured meals will appear here as they become available.'),
      findsOneWidget,
    );
  });

  testWidgets('SavedMealPage renders meta line and Remove saved meal sheet', (
    tester,
  ) async {
    final saved = SavedMeal(
      id: 1,
      mealId: 10,
      recipeId: 715497,
      recipeTitle: 'Cauliflower pasta',
      snapshot: RecipeDetail(
        id: 715497,
        title: 'Cauliflower pasta',
        calories: 584,
        servings: 2,
        readyInMinutes: 45,
        healthScore: 19,
        ingredients: ['1 tbsp butter'],
      ),
    );

    await tester.pumpWidget(
      Provider<CookieRequest>(
        create: (_) => CookieRequest(),
        child: MaterialApp(home: SavedMealPage(savedMeal: saved)),
      ),
    );

    expect(find.text('SAVED MEAL'), findsOneWidget);
    expect(find.text('45 min  ·  Serves 2  ·  584 kcal per serving'), findsOneWidget);
    expect(find.text('Ingredients and nutrition'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pumpAndSettle();

    expect(find.text('Remove saved meal?'), findsOneWidget);
    expect(find.text('Remove meal'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });

  test('MealListResponse parses today meal and enriched past_meals JSON', () {
    final json = {
      'today': {
        'id': 10,
        'date': '2026-10-25',
        'recipe_id': 715497,
        'is_today': true,
        'is_saved': true,
        'recipe': {
          'id': 715497,
          'title': 'Cauliflower pasta',
          'calories': 584,
          'servings': 2,
          'ready_in_minutes': 45,
          'health_score': 19,
          'ingredients': ['1 tbsp butter'],
          'key_nutrients': [
            {'name': 'Calories', 'display': '584.0 kcal'},
          ],
          'instructions': [],
          'source_url':
              'https://spoonacular.com/recipes/cauliflower-pasta-715497',
        },
        'comments': [
          {
            'id': 5,
            'username': 'Sasa',
            'text': 'Delicious!',
            'created_at': '2026-10-25T10:00:00Z',
            'is_owner': true,
          },
        ],
      },
      'past_meals': [
        {
          'id': 9,
          'date': '2026-10-24',
          'recipe_id': 12345,
          'title': 'Roasted Squash Soup',
          'ready_in_minutes': 35,
          'servings': 4,
        },
      ],
    };

    final parsed = MealListResponse.fromJson(json);
    expect(parsed.today.id, 10);
    expect(parsed.today.isSaved, true);
    expect(parsed.today.recipe?.title, 'Cauliflower pasta');
    expect(parsed.today.recipe?.calories, 584);
    expect(parsed.today.comments.length, 1);
    expect(parsed.today.comments.first.isOwner, true);
    expect(parsed.pastMeals.length, 1);
    expect(parsed.pastMeals.first.title, 'Roasted Squash Soup');
    expect(parsed.pastMeals.first.readyInMinutes, 35);
    expect(parsed.pastMeals.first.servings, 4);
  });

  test('SavedMeal parses snapshot_data JSON cleanly', () {
    final json = {
      'id': 1,
      'meal_id': 10,
      'recipe_id': 715497,
      'recipe_title': 'Cauliflower pasta',
      'snapshot_data': {
        'id': 715497,
        'title': 'Cauliflower pasta',
        'calories': 584,
        'servings': 2,
        'ready_in_minutes': 45,
        'health_score': 19,
        'ingredients': ['1 tbsp butter'],
      },
      'created_at': '2026-10-25T10:00:00Z',
    };

    final saved = SavedMeal.fromJson(json);
    expect(saved.mealId, 10);
    expect(saved.recipeTitle, 'Cauliflower pasta');
    expect(saved.snapshot?.readyInMinutes, 45);
    expect(saved.snapshot?.healthScore, 19);
  });
}
