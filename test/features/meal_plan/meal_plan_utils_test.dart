import 'package:flutter_test/flutter_test.dart';
import 'package:spoonfed_mobile/features/meal_plan/models/plan_form_options.dart';
import 'package:spoonfed_mobile/features/meal_plan/models/recipe.dart';
import 'package:spoonfed_mobile/features/meal_plan/utils/formatters.dart';
import 'package:spoonfed_mobile/features/meal_plan/utils/plan_validation.dart';

void main() {
  const full = RecipeSummary(
    id: 1,
    title: 'Overnight oats',
    readyInMinutes: 10,
    servings: 1,
    calories: 1450,
    protein: 21.4,
    carbs: 50,
    fat: 12.4,
  );
  const bare = RecipeSummary(id: 2, title: 'Mystery stew');

  group('Formatters', () {
    test('format numbers with thousands separators', () {
      expect(formatNumber(0), '0');
      expect(formatNumber(999), '999');
      expect(formatNumber(1000), '1,000');
      expect(formatNumber(1234567), '1,234,567');
      expect(formatNumber(-1234), '-1,234');
    });

    test('format dates the way the screens show them', () {
      final monday = DateTime(2026, 12, 14);
      final sunday = DateTime(2026, 3, 1);
      expect(formatDayMonth(monday), '14 Dec');
      expect(formatLongDate(monday), '14 December 2026');
      expect(formatNumericDate(sunday), '01/03/2026');
      expect(formatWeekdayDate(monday), 'Mon, 14 Dec');
      expect(weekdayName(sunday), 'Sunday');
      expect(formatShortDate(monday), '14 Dec 2026');
    });

    test('describe plan length and date ranges', () {
      final start = DateTime(2026, 12, 14);
      final end = DateTime(2026, 12, 20);
      expect(daysLabel(1), '1 day');
      expect(daysLabel(7), '7 days');
      expect(fullDateRange(start, start, 1), '14 Dec 2026');
      expect(fullDateRange(start, end, 7), '14 Dec 2026 – 20 Dec 2026');
      expect(
        planDatesLine(start, end, 7),
        '14 Dec 2026 – 20 Dec 2026 · 7 days',
      );
    });

    test('label calories and join parts', () {
      expect(calorieGoalLabel(2000), '2,000 kcal/day');
      expect(caloriesLabel(450), '450 kcal');
      expect(joinParts(['a', null, ' ', 'b']), 'a · b');
      expect(joinParts([]), '');
    });

    test('summarize recipes with every detail', () {
      expect(mealMeta(full), '10 min · 1,450 kcal');
      expect(macrosLine(full), 'P 21.4 g · C 50.0 g · F 12.4 g');
      expect(recipeCardMeta(full), '10 min · 1 serving');
      expect(
        recipeCardMeta(const RecipeSummary(id: 3, title: 'Soup', servings: 4)),
        '4 servings',
      );
      expect(recipeCardNutrition(full), '1,450 kcal · P 21 g');
      expect(optionMeta(full), '10 min · 1,450 kcal · P 21 g');
      expect(
        recipeDetailMeta(full),
        '10 min  ·  Serves 1  ·  1,450 kcal per serving',
      );
      expect(currentMealLine(full), 'Overnight oats · 1,450 kcal');
      expect(
        replacedMealLine('Breakfast', full),
        'Breakfast · 10 min · 1,450 kcal',
      );
    });

    test('summarize recipes with nothing known', () {
      expect(mealMeta(bare), '');
      expect(macrosLine(bare), '');
      expect(recipeCardMeta(bare), '');
      expect(recipeCardNutrition(bare), '');
      expect(optionMeta(bare), '');
      expect(recipeDetailMeta(bare), '');
      expect(currentMealLine(bare), 'Mystery stew');
      expect(replacedMealLine('Lunch', bare), 'Lunch');
    });

    test('count filtered recipes', () {
      expect(filteredCount(1, ['Vegan']), '1 recipe shown · Vegan');
      expect(filteredCount(3, []), '3 recipes shown');
    });
  });

  group('Plan validation', () {
    const days = NumberRange(min: 1, max: 14, defaultValue: 7);
    const calories = NumberRange(min: 1000, max: 5000, defaultValue: 2000);

    Map<String, String> validate({
      String name = 'Green week',
      String dayCount = '7',
      String goal = '',
      List<String> diets = const [],
    }) {
      return validatePlanInput(
        name: name,
        days: dayCount,
        calorieGoal: goal,
        diets: diets,
        dayRange: days,
        calorieRange: calories,
      );
    }

    test('accepts a valid plan with or without a calorie goal', () {
      expect(validate(), isEmpty);
      expect(validate(goal: ' 2500 ', diets: ['vegan', 'halal']), isEmpty);
    });

    test('flags each invalid field', () {
      expect(validate(name: '  '), {'name': 'Give your plan a name.'});
      expect(validate(dayCount: 'x'), {
        'days': 'Enter a number between 1 and 14.',
      });
      expect(validate(dayCount: '15').keys, ['days']);
      expect(validate(goal: 'lots'), {
        'calorie_goal': 'Enter a goal between 1,000 and 5,000 kcal.',
      });
      expect(validate(goal: '900').keys, ['calorie_goal']);
      expect(validate(diets: ['ketogenic', 'vegan']), {
        'diet': dietConflictMessage,
      });
    });

    test('pick the first server error per field and find unmatched ones', () {
      final errors = firstErrors({
        'name': ['Too long.', 'Bad.'],
        'days': [],
        'plan': ['Plan limit reached.'],
      });
      expect(errors, {'name': 'Too long.', 'plan': 'Plan limit reached.'});
      expect(unmatchedError(errors), 'Plan limit reached.');
      expect(unmatchedError({'name': 'Too long.'}), isNull);
    });
  });
}
