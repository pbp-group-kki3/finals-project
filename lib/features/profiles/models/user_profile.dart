/// Represents a single selectable option for Diet or Allergy preferences
class PreferenceChoice {
  final String value;
  final String label;

  const PreferenceChoice({
    required this.value,
    required this.label,
  });

  factory PreferenceChoice.fromJson(Map<String, dynamic> json) {
    return PreferenceChoice(
      value: (json['value'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
    );
  }
}


class ComputedPreferences {
  final List<String> diet;
  final List<String> allergies;
  final List<String> offTags;
  final List<String> spoonacularIntolerances;
  final String excludeIngredients;

  const ComputedPreferences({
    required this.diet,
    required this.allergies,
    required this.offTags,
    required this.spoonacularIntolerances,
    required this.excludeIngredients,
  });

  factory ComputedPreferences.fromJson(Map<String, dynamic> json) {
    return ComputedPreferences(
      diet: _stringList(json['diet']),
      allergies: _stringList(json['allergies']),
      offTags: _stringList(json['off_tags']),
      spoonacularIntolerances: _stringList(json['spoonacular_intolerances']),
      excludeIngredients: (json['exclude_ingredients'] ?? '').toString(),
    );
  }
}


class UserProfile {
  final String username;
  final String email;
  final String fullName;
  final String dateOfBirth;
  final String domicile;
  final String? profilePictureUrl;
  final List<String> diet;
  final List<String> allergies;
  final int? calorieTarget;
  final int mealsPerDay;
  final ComputedPreferences computedPreferences;
  final List<PreferenceChoice> availableDiets;
  final List<PreferenceChoice> availableAllergies;

  const UserProfile({
    required this.username,
    required this.email,
    required this.fullName,
    required this.dateOfBirth,
    required this.domicile,
    required this.profilePictureUrl,
    required this.diet,
    required this.allergies,
    required this.calorieTarget,
    required this.mealsPerDay,
    required this.computedPreferences,
    required this.availableDiets,
    required this.availableAllergies,
  });

  /// Default diet choices 
  static const List<PreferenceChoice> defaultDiets = [
    PreferenceChoice(value: 'halal', label: 'Halal'),
    PreferenceChoice(value: 'vegetarian', label: 'Vegetarian'),
    PreferenceChoice(value: 'vegan', label: 'Vegan'),
    PreferenceChoice(value: 'pescatarian', label: 'Pescatarian'),
  ];

  /// Default allergy choices 
  static const List<PreferenceChoice> defaultAllergies = [
    PreferenceChoice(value: 'Milk', label: 'Milk'),
    PreferenceChoice(value: 'Peanuts', label: 'Peanuts'),
    PreferenceChoice(value: 'Gluten', label: 'Gluten'),
    PreferenceChoice(value: 'Soy', label: 'Soy'),
    PreferenceChoice(value: 'Eggs', label: 'Eggs'),
    PreferenceChoice(value: 'Fish', label: 'Fish'),
    PreferenceChoice(value: 'Shellfish', label: 'Shellfish'),
    PreferenceChoice(value: 'Sesame', label: 'Sesame'),
    PreferenceChoice(value: 'Tree nuts', label: 'Tree nuts'),
  ];

  
  String get displayName =>
      fullName.trim().isNotEmpty ? fullName.trim() : username;

 
  String get initial =>
      displayName.isNotEmpty ? displayName[0].toUpperCase() : '?';

  /// Human-readable diet labels (e.g. "Vegetarian, Halal")
  String get dietSummary {
    if (diet.isEmpty) return 'None selected';
    final labelMap = {
      for (final choice in availableDiets) choice.value: choice.label,
    };
    return diet.map((value) => labelMap[value] ?? value).join(', ');
  }

  /// Human-readable allergies label (e.g. "None selected" or "Milk, Peanuts").
  String get allergySummary {
    if (allergies.isEmpty) return 'None selected';
    return allergies.join(', ');
  }

  String get heroSubtitle {
    final dietPart = diet.isEmpty ? 'No diet set' : dietSummary;
    final formattedKcal = _formatNumber(calorieTarget ?? 2000);
    final kcalPart = calorieTarget != null
        ? '$formattedKcal kcal daily target'
        : '2,000 kcal reference';
    return '$dietPart · $kcalPart';
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawPicture = json['profile_picture']?.toString();
    final diets = (json['available_diets'] as List<dynamic>?)
            ?.map((item) => PreferenceChoice.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList() ??
        defaultDiets;
    final allergies = (json['available_allergies'] as List<dynamic>?)
            ?.map((item) => PreferenceChoice.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList() ??
        defaultAllergies;

    final computed = ComputedPreferences.fromJson(
      Map<String, dynamic>.from((json['computed_preferences'] as Map?) ?? const {}),
    );
    return UserProfile(
      username: (json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      dateOfBirth: (json['date_of_birth'] ?? '').toString(),
      domicile: (json['domicile'] ?? '').toString(),
      profilePictureUrl:
          (rawPicture != null && rawPicture.isNotEmpty) ? rawPicture : null,
      diet: json['diet'] is List ? _stringList(json['diet']) : computed.diet,
      allergies: json['allergies'] is List ? _stringList(json['allergies']) : computed.allergies,
      calorieTarget: json['calorie_target'] is int
          ? json['calorie_target'] as int
          : int.tryParse((json['calorie_target'] ?? '').toString()),
      mealsPerDay: json['meals_per_day'] is int
          ? json['meals_per_day'] as int
          : int.tryParse((json['meals_per_day'] ?? '3').toString()) ?? 3,
      computedPreferences: computed,
      availableDiets: diets.isNotEmpty ? diets : defaultDiets,
      availableAllergies: allergies.isNotEmpty ? allergies : defaultAllergies,
    );
  }
}

List<String> _stringList(dynamic value) {
  if (value is List) {
    return value.map((item) => item.toString()).where((s) => s.isNotEmpty).toList();
  }
  return const [];
}

String _formatNumber(int value) {
  final str = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    if (i > 0 && (str.length - i) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(str[i]);
  }
  return buffer.toString();
}
