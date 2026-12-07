import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonfed_mobile/main.dart';
import 'package:spoonfed_mobile/features/food_of_the_day/models/past_meal_item.dart';
import 'package:spoonfed_mobile/features/food_of_the_day/models/saved_meal.dart';

void main() {
  testWidgets('App launches and navigates to Daily (Food of the Day)', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    // Verify bottom navigation destinations render
    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Daily'), findsOneWidget);
    expect(find.text('Plan'), findsOneWidget);
    expect(find.text('Compare'), findsOneWidget);
    expect(find.text('Blog'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    // Navigate to Daily tab
    await tester.tap(find.byIcon(Icons.restaurant));
    await tester.pump();

    expect(find.byType(NavigationBar), findsOneWidget);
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
          'source_url': 'https://spoonacular.com/recipes/cauliflower-pasta-715497',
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
