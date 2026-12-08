import 'json_values.dart';
import 'recipe.dart';

class MealPlanSummary {
  const MealPlanSummary({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.days,
    this.diets = const [],
    this.dietLabels = const [],
    this.allergies = const [],
    this.allergyLabels = const [],
    this.includeSnack = false,
    required this.calorieGoal,
    this.mealCount = 0,
  });

  factory MealPlanSummary.fromJson(Map<String, dynamic> json) {
    final start = readDate(json['start_date']) ?? DateTime.now();
    final days = readInt(json['days']) ?? 1;
    return MealPlanSummary(
      id: readInt(json['id']) ?? 0,
      name: readString(json['name']),
      startDate: start,
      endDate:
          readDate(json['end_date']) ?? start.add(Duration(days: days - 1)),
      days: days,
      diets: readStrings(json['diets']),
      dietLabels: readStrings(json['diet_labels']),
      allergies: readStrings(json['allergies']),
      allergyLabels: readStrings(json['allergy_labels']),
      includeSnack: readBool(json['include_snack']),
      calorieGoal: readInt(json['calorie_goal']) ?? 0,
      mealCount: readInt(json['meal_count']) ?? 0,
    );
  }

  final int id;
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final int days;
  final List<String> diets;
  final List<String> dietLabels;
  final List<String> allergies;
  final List<String> allergyLabels;
  final bool includeSnack;
  final int calorieGoal;
  final int mealCount;

  bool get isHalal => diets.contains('halal');
}

class PlanMeal {
  const PlanMeal({
    required this.id,
    required this.slot,
    required this.slotLabel,
    required this.recipe,
  });

  factory PlanMeal.fromJson(Map<String, dynamic> json) {
    final slot = readString(json['slot']);
    return PlanMeal(
      id: readInt(json['id']) ?? 0,
      slot: slot,
      slotLabel: readOptionalString(json['slot_label']) ?? _capitalize(slot),
      recipe: RecipeSummary.fromJson(readMap(json['recipe'])),
    );
  }

  final int id;
  final String slot;
  final String slotLabel;
  final RecipeSummary recipe;

  PlanMeal withRecipe(RecipeSummary newRecipe) {
    return PlanMeal(
      id: id,
      slot: slot,
      slotLabel: slotLabel,
      recipe: newRecipe,
    );
  }
}

class PlanDay {
  const PlanDay({
    required this.day,
    required this.date,
    this.calories,
    this.meals = const [],
  });

  factory PlanDay.fromJson(Map<String, dynamic> json) {
    return PlanDay(
      day: readInt(json['day']) ?? 1,
      date: readDate(json['date']) ?? DateTime.now(),
      calories: readInt(json['calories']),
      meals: [
        for (final item in readMaps(json['meals'])) PlanMeal.fromJson(item),
      ],
    );
  }

  final int day;
  final DateTime date;
  final int? calories;
  final List<PlanMeal> meals;

  PlanDay withMeal(PlanMeal updated) {
    final newMeals = [
      for (final meal in meals) meal.id == updated.id ? updated : meal,
    ];
    final known = <int>[for (final meal in newMeals) ?meal.recipe.calories];
    return PlanDay(
      day: day,
      date: date,
      calories: known.isEmpty ? null : known.reduce((a, b) => a + b),
      meals: newMeals,
    );
  }
}

class MealPlanDetail {
  const MealPlanDetail({
    required this.plan,
    this.schedule = const [],
    this.error,
  });

  factory MealPlanDetail.fromJson(Map<String, dynamic> json) {
    return MealPlanDetail(
      plan: MealPlanSummary.fromJson(json),
      schedule: [
        for (final item in readMaps(json['schedule'])) PlanDay.fromJson(item),
      ],
      error: readOptionalString(json['error']),
    );
  }

  final MealPlanSummary plan;
  final List<PlanDay> schedule;
  final String? error;
}

class PlanSaveResult {
  const PlanSaveResult({
    required this.plan,
    this.warning,
    this.newMeals = false,
  });

  factory PlanSaveResult.fromJson(Map<String, dynamic> json) {
    return PlanSaveResult(
      plan: MealPlanSummary.fromJson(json),
      warning: readOptionalString(json['warning']),
      newMeals: readBool(json['new_meals']),
    );
  }

  final MealPlanSummary plan;
  final String? warning;
  final bool newMeals;
}

class ReplacementChoices {
  const ReplacementChoices({
    this.current,
    this.options = const [],
    this.nextRound = 1,
  });

  factory ReplacementChoices.fromJson(Map<String, dynamic> json) {
    final current = json['current'];
    return ReplacementChoices(
      current: current is Map ? RecipeSummary.fromJson(readMap(current)) : null,
      options: [
        for (final item in readMaps(json['options']))
          ReplacementOption.fromJson(item),
      ],
      nextRound: readInt(json['next_round']) ?? 1,
    );
  }

  final RecipeSummary? current;
  final List<ReplacementOption> options;
  final int nextRound;
}

class ReplacedMeal {
  const ReplacedMeal({
    required this.id,
    required this.day,
    required this.slot,
    required this.slotLabel,
    required this.recipe,
  });

  factory ReplacedMeal.fromJson(Map<String, dynamic> json) {
    final slot = readString(json['slot']);
    return ReplacedMeal(
      id: readInt(json['id']) ?? 0,
      day: readInt(json['day']) ?? 1,
      slot: slot,
      slotLabel: readOptionalString(json['slot_label']) ?? _capitalize(slot),
      recipe: RecipeSummary.fromJson(readMap(json['recipe'])),
    );
  }

  final int id;
  final int day;
  final String slot;
  final String slotLabel;
  final RecipeSummary recipe;

  PlanMeal toPlanMeal() {
    return PlanMeal(id: id, slot: slot, slotLabel: slotLabel, recipe: recipe);
  }
}

class PlanDraft {
  const PlanDraft({
    required this.name,
    required this.startDate,
    required this.days,
    this.diets = const [],
    this.allergies = const [],
    this.includeSnack = false,
    this.calorieGoal,
  });

  final String name;
  final DateTime startDate;
  final int days;
  final List<String> diets;
  final List<String> allergies;
  final bool includeSnack;
  final int? calorieGoal;

  Map<String, Object?> toJson() {
    final month = startDate.month.toString().padLeft(2, '0');
    final day = startDate.day.toString().padLeft(2, '0');
    return {
      'name': name,
      'start_date': '${startDate.year}-$month-$day',
      'days': days,
      'diet': diets,
      'allergies': allergies,
      'include_snack': includeSnack,
      'calorie_goal': calorieGoal,
    };
  }
}

String _capitalize(String text) {
  if (text.isEmpty) {
    return text;
  }
  return text[0].toUpperCase() + text.substring(1);
}
