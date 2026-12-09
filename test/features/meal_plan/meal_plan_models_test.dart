import 'package:flutter_test/flutter_test.dart';
import 'package:spoonfed_mobile/features/meal_plan/models/json_values.dart';
import 'package:spoonfed_mobile/features/meal_plan/models/meal_plan.dart';
import 'package:spoonfed_mobile/features/meal_plan/models/plan_form_options.dart';
import 'package:spoonfed_mobile/features/meal_plan/models/recipe.dart';

import 'meal_plan_test_support.dart';

void main() {
  group('JSON readers', () {
    test('read numbers from numbers and numeric strings only', () {
      expect(readInt(3.7), 3);
      expect(readInt('12'), 12);
      expect(readInt('twelve'), isNull);
      expect(readInt(null), isNull);
      expect(readDouble(3), 3.0);
      expect(readDouble('2.5'), 2.5);
      expect(readDouble(true), isNull);
    });

    test('read strings, optional strings and booleans', () {
      expect(readString(null), '');
      expect(readString('oats'), 'oats');
      expect(readString(5), '5');
      expect(readOptionalString('   '), isNull);
      expect(readOptionalString(' halal '), 'halal');
      expect(readBool(true), isTrue);
      expect(readBool('true'), isFalse);
      expect(readStrings('halal'), isEmpty);
      expect(readStrings([1, 'a', null]), ['1', 'a', '']);
    });

    test('read dates as calendar days', () {
      expect(readDate(20261214), isNull);
      expect(readDate('not a date'), isNull);
      expect(readDate('2026-12-14T10:30:00Z'), DateTime(2026, 12, 14));
    });

    test('read maps and lists of maps', () {
      final typed = <String, dynamic>{'a': 1};
      expect(identical(readMap(typed), typed), isTrue);
      expect(readMap({1: 'one'}), {'1': 'one'});
      expect(readMap('x'), isEmpty);
      expect(readMaps('x'), isEmpty);
      expect(
        readMaps([
          {'a': 1},
          'x',
        ]),
        [
          {'a': 1},
          <String, dynamic>{},
        ],
      );
    });
  });

  group('Recipe models', () {
    test('RecipeSummary parses every field', () {
      final recipe = RecipeSummary.fromJson(
        recipeJson(5, 'Oats', extra: {'image_url': 'https://x/oats.jpg'}),
      );
      expect(recipe.id, 5);
      expect(recipe.title, 'Oats');
      expect(recipe.imageUrl, 'https://x/oats.jpg');
      expect(recipe.readyInMinutes, 20);
      expect(recipe.servings, 2);
      expect(recipe.calories, 450);
      expect(recipe.protein, 21.4);
      expect(recipe.carbs, 50.0);
      expect(recipe.fat, 12.4);
      expect(recipe.sourceName, 'Spoonacular');
      expect(recipe.labels, ['Halal', 'Vegetarian']);
      expect(recipe.available, isTrue);
    });

    test('RecipeSummary falls back for missing values', () {
      final recipe = RecipeSummary.fromJson({'available': false});
      expect(recipe.id, 0);
      expect(recipe.title, '');
      expect(recipe.calories, isNull);
      expect(recipe.labels, isEmpty);
      expect(recipe.available, isFalse);
    });

    test('ReplacementOption and RecipePage parse lists', () {
      final option = ReplacementOption.fromJson({
        ...recipeJson(9, 'Soup'),
        'in_plan': true,
      });
      expect(option.recipe.title, 'Soup');
      expect(option.inPlan, isTrue);

      final page = RecipePage.fromJson(
        recipePageJson(
          [recipeJson(1, 'A'), recipeJson(2, 'B')],
          page: 2,
          total: 30,
          nextPage: 3,
        ),
      );
      expect(page.results.map((recipe) => recipe.title), ['A', 'B']);
      expect(page.page, 2);
      expect(page.total, 30);
      expect(page.nextPage, 3);

      final bare = RecipePage.fromJson({
        'results': [recipeJson(1, 'A')],
      });
      expect(bare.page, 1);
      expect(bare.total, 1);
      expect(bare.nextPage, isNull);
    });

    test('RecipeFilters only sends filters that are set', () {
      expect(const RecipeFilters(query: '  ').toQuery(), isEmpty);
      expect(
        const RecipeFilters(
          query: ' oats ',
          meal: 'breakfast',
          diet: 'vegan',
          maxCalories: 600,
          maxMinutes: 30,
          glutenFree: true,
          dairyFree: true,
          sustainable: true,
        ).toQuery(),
        {
          'q': 'oats',
          'meal': 'breakfast',
          'diet': 'vegan',
          'max_calories': '600',
          'max_minutes': '30',
          'gluten_free': 'true',
          'dairy_free': 'true',
          'sustainable': 'true',
        },
      );
    });

    test('RecipeDetail trims ingredients and steps and drops blanks', () {
      final detail = RecipeDetail.fromJson({
        ...recipeJson(3, 'Curry'),
        'ingredients': [' 1 onion ', '', '   '],
        'steps': ['Chop.', ' ', ' Cook. '],
      });
      expect(detail.recipe.title, 'Curry');
      expect(detail.ingredients, ['1 onion']);
      expect(detail.steps, ['Chop.', 'Cook.']);
    });
  });

  group('Meal plan models', () {
    test('MealPlanSummary parses a plan', () {
      final plan = MealPlanSummary.fromJson(planJson(days: 2));
      expect(plan.id, 7);
      expect(plan.name, 'Green week');
      expect(plan.startDate, DateTime(2026, 12, 14));
      expect(plan.endDate, DateTime(2026, 12, 15));
      expect(plan.days, 2);
      expect(plan.diets, ['halal']);
      expect(plan.dietLabels, ['Halal']);
      expect(plan.allergies, ['peanut']);
      expect(plan.allergyLabels, ['Peanuts']);
      expect(plan.includeSnack, isFalse);
      expect(plan.calorieGoal, 2000);
      expect(plan.mealCount, 6);
      expect(plan.isHalal, isTrue);
    });

    test('MealPlanSummary works out missing dates and counts', () {
      final plan = MealPlanSummary.fromJson({
        'start_date': '2026-12-14',
        'days': 3,
      });
      expect(plan.endDate, DateTime(2026, 12, 16));
      expect(plan.calorieGoal, 0);
      expect(plan.mealCount, 0);
      expect(plan.isHalal, isFalse);

      final undated = MealPlanSummary.fromJson({});
      expect(undated.days, 1);
      expect(undated.endDate, undated.startDate);
    });

    test('PlanMeal labels its slot and swaps recipes', () {
      final meal = PlanMeal.fromJson({
        'id': 4,
        'slot': 'dinner',
        'recipe': recipeJson(1, 'Curry'),
      });
      expect(meal.slotLabel, 'Dinner');
      final swapped = meal.withRecipe(
        RecipeSummary.fromJson(recipeJson(2, 'Chili')),
      );
      expect(swapped.id, 4);
      expect(swapped.slot, 'dinner');
      expect(swapped.slotLabel, 'Dinner');
      expect(swapped.recipe.title, 'Chili');
      expect(PlanMeal.fromJson({}).slotLabel, '');
    });

    test('PlanDay recalculates calories when a meal changes', () {
      final day = PlanDay.fromJson({
        'day': 2,
        'date': '2026-12-15',
        'calories': 900,
        'meals': [
          mealJson(1, 'breakfast', recipeJson(10, 'Oats')),
          mealJson(2, 'lunch', recipeJson(11, 'Soup')),
        ],
      });
      expect(day.day, 2);
      expect(day.date, DateTime(2026, 12, 15));
      expect(day.calories, 900);

      final updated = day.withMeal(
        PlanMeal.fromJson(
          mealJson(
            2,
            'lunch',
            recipeJson(12, 'Salad', extra: {'calories': 300}),
          ),
        ),
      );
      expect(updated.calories, 750);
      expect(updated.meals.last.recipe.title, 'Salad');

      final unknown = PlanDay.fromJson({
        'meals': [
          mealJson(1, 'breakfast', {'id': 1, 'title': 'Oats'}),
        ],
      });
      expect(unknown.day, 1);
      expect(
        unknown
            .withMeal(
              unknown.meals.first.withRecipe(
                const RecipeSummary(id: 2, title: 'Toast'),
              ),
            )
            .calories,
        isNull,
      );
    });

    test('MealPlanDetail, PlanSaveResult and ReplacementChoices parse', () {
      final detail = MealPlanDetail.fromJson(
        planDetailJson(notice: 'Some meals could not be loaded.'),
      );
      expect(detail.plan.name, 'Green week');
      expect(detail.schedule, hasLength(2));
      expect(detail.schedule.first.meals, hasLength(3));
      expect(detail.error, 'Some meals could not be loaded.');

      final saved = PlanSaveResult.fromJson({
        ...planJson(),
        'warning': 'Only 5 recipes matched.',
        'new_meals': true,
      });
      expect(saved.plan.id, 7);
      expect(saved.warning, 'Only 5 recipes matched.');
      expect(saved.newMeals, isTrue);

      final choices = ReplacementChoices.fromJson({
        'current': recipeJson(1, 'Oats'),
        'options': [
          {...recipeJson(2, 'Toast'), 'in_plan': false},
        ],
        'next_round': 2,
      });
      expect(choices.current?.title, 'Oats');
      expect(choices.options.single.recipe.title, 'Toast');
      expect(choices.nextRound, 2);

      final empty = ReplacementChoices.fromJson({'current': 'none'});
      expect(empty.current, isNull);
      expect(empty.options, isEmpty);
      expect(empty.nextRound, 1);
    });

    test('ReplacedMeal converts to a plan meal', () {
      final replaced = ReplacedMeal.fromJson({
        'id': 12,
        'day': 2,
        'slot': 'lunch',
        'recipe': recipeJson(5, 'Tofu bowl'),
      });
      expect(replaced.day, 2);
      expect(replaced.slotLabel, 'Lunch');
      final meal = replaced.toPlanMeal();
      expect(meal.id, 12);
      expect(meal.slot, 'lunch');
      expect(meal.recipe.title, 'Tofu bowl');
      expect(ReplacedMeal.fromJson({}).day, 1);
    });

    test('PlanDraft serializes for the API', () {
      final draft = PlanDraft(
        name: 'Green week',
        startDate: DateTime(2026, 3, 4),
        days: 5,
        diets: const ['vegan'],
        allergies: const ['soy'],
        includeSnack: true,
        calorieGoal: 1800,
      );
      expect(draft.toJson(), {
        'name': 'Green week',
        'start_date': '2026-03-04',
        'days': 5,
        'diet': ['vegan'],
        'allergies': ['soy'],
        'include_snack': true,
        'calorie_goal': 1800,
      });
    });
  });

  group('Plan form options', () {
    test('parse choices, ranges and defaults', () {
      final options = PlanFormOptions.fromJson(
        formOptionsJson(
          diets: ['halal'],
          allergies: ['soy'],
          includeSnack: true,
        ),
      );
      expect(options.diets.map((choice) => choice.key), contains('ketogenic'));
      expect(options.allergies, hasLength(8));
      expect(options.mealTypes.first.label, 'Any meal');
      expect(options.days.min, 1);
      expect(options.days.max, 14);
      expect(options.days.defaultValue, 7);
      expect(options.calorieGoal.defaultValue, 2000);
      expect(options.defaults.startDate, DateTime(2026, 12, 14));
      expect(options.defaults.diets, ['halal']);
      expect(options.defaults.allergies, ['soy']);
      expect(options.defaults.includeSnack, isTrue);
    });

    test('fall back when the server sends nothing', () {
      final options = PlanFormOptions.fromJson({});
      final now = DateTime.now();
      expect(options.diets, PlanFormOptions.fallbackDiets);
      expect(options.allergies, PlanFormOptions.fallbackAllergies);
      expect(options.mealTypes, PlanFormOptions.fallbackMealTypes);
      expect(
        options.days.defaultValue,
        PlanFormOptions.fallbackDays.defaultValue,
      );
      expect(options.calorieGoal.max, PlanFormOptions.fallbackCalories.max);
      expect(
        options.defaults.startDate,
        DateTime(now.year, now.month, now.day),
      );
      expect(options.defaults.diets, isEmpty);
      expect(options.defaults.includeSnack, isFalse);
    });

    test('NumberRange checks bounds inclusively', () {
      const range = NumberRange(min: 1, max: 14, defaultValue: 7);
      expect(range.contains(1), isTrue);
      expect(range.contains(14), isTrue);
      expect(range.contains(0), isFalse);
      expect(range.contains(15), isFalse);
      final parsed = NumberRange.fromJson({'min': '2'}, range);
      expect(parsed.min, 2);
      expect(parsed.max, 14);
      expect(
        Choice.fromJson({'key': 'vegan', 'label': 'Vegan'}).label,
        'Vegan',
      );
    });

    test('label helpers find, format and filter choices', () {
      const choices = PlanFormOptions.fallbackAllergies;
      expect(labelFor(choices, 'peanut'), 'Peanuts');
      expect(labelFor(choices, 'tree_nut_oil'), 'Tree nut oil');
      expect(labelFor(choices, ''), '');
      expect(labelsFor(choices, ['soy', 'gluten']), ['Gluten free', 'Soy']);
      expect(
        visibleAllergies(choices, const []).map((choice) => choice.key),
        isNot(contains('sesame')),
      );
      expect(
        visibleAllergies(choices, const ['sesame']).map((choice) => choice.key),
        contains('sesame'),
      );
    });
  });
}
