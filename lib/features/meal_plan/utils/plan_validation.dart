import '../models/plan_form_options.dart';
import 'formatters.dart';

const List<String> plantBasedDiets = ['vegetarian', 'vegan', 'pescatarian'];

const String dietConflictMessage =
    "Ketogenic can't be combined with vegetarian, vegan or pescatarian in one plan.";

Map<String, String> validatePlanInput({
  required String name,
  required String days,
  required String calorieGoal,
  required List<String> diets,
  required NumberRange dayRange,
  required NumberRange calorieRange,
}) {
  final errors = <String, String>{};
  if (name.trim().isEmpty) {
    errors['name'] = 'Give your plan a name.';
  }
  final dayCount = int.tryParse(days.trim());
  if (dayCount == null || !dayRange.contains(dayCount)) {
    errors['days'] =
        'Enter a number between ${dayRange.min} and ${dayRange.max}.';
  }
  final calories = calorieGoal.trim();
  if (calories.isNotEmpty) {
    final value = int.tryParse(calories);
    if (value == null || !calorieRange.contains(value)) {
      errors['calorie_goal'] =
          'Enter a goal between ${formatNumber(calorieRange.min)} '
          'and ${formatNumber(calorieRange.max)} kcal.';
    }
  }
  if (diets.contains('ketogenic') && diets.any(plantBasedDiets.contains)) {
    errors['diet'] = dietConflictMessage;
  }
  return errors;
}

Map<String, String> firstErrors(Map<String, List<String>> fieldErrors) {
  return {
    for (final entry in fieldErrors.entries)
      if (entry.value.isNotEmpty) entry.key: entry.value.first,
  };
}

const Set<String> planFormFields = {
  'name',
  'start_date',
  'days',
  'diet',
  'allergies',
  'include_snack',
  'calorie_goal',
};

String? unmatchedError(Map<String, String> errors) {
  for (final entry in errors.entries) {
    if (!planFormFields.contains(entry.key)) {
      return entry.value;
    }
  }
  return null;
}
