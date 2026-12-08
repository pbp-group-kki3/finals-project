import 'json_values.dart';

class Choice {
  const Choice(this.key, this.label);

  factory Choice.fromJson(Map<String, dynamic> json) {
    return Choice(readString(json['key']), readString(json['label']));
  }

  final String key;
  final String label;
}

class NumberRange {
  const NumberRange({
    required this.min,
    required this.max,
    required this.defaultValue,
  });

  factory NumberRange.fromJson(
    Map<String, dynamic> json,
    NumberRange fallback,
  ) {
    return NumberRange(
      min: readInt(json['min']) ?? fallback.min,
      max: readInt(json['max']) ?? fallback.max,
      defaultValue: readInt(json['default']) ?? fallback.defaultValue,
    );
  }

  final int min;
  final int max;
  final int defaultValue;

  bool contains(int value) => value >= min && value <= max;
}

class PlanDefaults {
  const PlanDefaults({
    required this.startDate,
    this.diets = const [],
    this.allergies = const [],
    this.includeSnack = false,
  });

  factory PlanDefaults.fromJson(Map<String, dynamic> json) {
    return PlanDefaults(
      startDate: readDate(json['start_date']) ?? _today(),
      diets: readStrings(json['diet']),
      allergies: readStrings(json['allergies']),
      includeSnack: readBool(json['include_snack']),
    );
  }

  final DateTime startDate;
  final List<String> diets;
  final List<String> allergies;
  final bool includeSnack;
}

class PlanFormOptions {
  const PlanFormOptions({
    required this.diets,
    required this.allergies,
    required this.mealTypes,
    required this.days,
    required this.calorieGoal,
    required this.defaults,
  });

  factory PlanFormOptions.fromJson(Map<String, dynamic> json) {
    final diets = [
      for (final item in readMaps(json['diets'])) Choice.fromJson(item),
    ];
    final allergies = [
      for (final item in readMaps(json['allergies'])) Choice.fromJson(item),
    ];
    final mealTypes = [
      for (final item in readMaps(json['meal_types'])) Choice.fromJson(item),
    ];
    return PlanFormOptions(
      diets: diets.isEmpty ? fallbackDiets : diets,
      allergies: allergies.isEmpty ? fallbackAllergies : allergies,
      mealTypes: mealTypes.isEmpty ? fallbackMealTypes : mealTypes,
      days: NumberRange.fromJson(readMap(json['days']), fallbackDays),
      calorieGoal: NumberRange.fromJson(
        readMap(json['calorie_goal']),
        fallbackCalories,
      ),
      defaults: PlanDefaults.fromJson(readMap(json['defaults'])),
    );
  }

  final List<Choice> diets;
  final List<Choice> allergies;
  final List<Choice> mealTypes;
  final NumberRange days;
  final NumberRange calorieGoal;
  final PlanDefaults defaults;

  static const List<Choice> fallbackDiets = [
    Choice('vegetarian', 'Vegetarian'),
    Choice('vegan', 'Vegan'),
    Choice('pescatarian', 'Pescatarian'),
    Choice('ketogenic', 'Ketogenic'),
    Choice('halal', 'Halal'),
  ];

  static const List<Choice> fallbackAllergies = [
    Choice('gluten', 'Gluten free'),
    Choice('dairy', 'Dairy free'),
    Choice('peanut', 'Peanuts'),
    Choice('tree_nut', 'Tree nuts'),
    Choice('egg', 'Eggs'),
    Choice('seafood', 'Seafood'),
    Choice('soy', 'Soy'),
    Choice('sesame', 'Sesame'),
  ];

  static const List<Choice> fallbackMealTypes = [
    Choice('', 'Any meal'),
    Choice('breakfast', 'Breakfast'),
    Choice('lunch', 'Lunch'),
    Choice('dinner', 'Dinner'),
    Choice('snack', 'Snack'),
  ];

  static const NumberRange fallbackDays = NumberRange(
    min: 1,
    max: 14,
    defaultValue: 7,
  );

  static const NumberRange fallbackCalories = NumberRange(
    min: 1000,
    max: 5000,
    defaultValue: 2000,
  );
}

String labelFor(List<Choice> choices, String key) {
  for (final choice in choices) {
    if (choice.key == key) {
      return choice.label;
    }
  }
  if (key.isEmpty) {
    return key;
  }
  return key[0].toUpperCase() + key.substring(1).replaceAll('_', ' ');
}

List<String> labelsFor(List<Choice> choices, List<String> keys) {
  return [
    for (final choice in choices)
      if (keys.contains(choice.key)) choice.label,
  ];
}

const List<String> alwaysShownAllergies = [
  'gluten',
  'dairy',
  'peanut',
  'tree_nut',
  'egg',
  'seafood',
  'soy',
];

List<Choice> visibleAllergies(List<Choice> allergies, List<String> selected) {
  return [
    for (final choice in allergies)
      if (alwaysShownAllergies.contains(choice.key) ||
          selected.contains(choice.key))
        choice,
  ];
}

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}
