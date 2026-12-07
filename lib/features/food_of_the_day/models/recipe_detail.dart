/// Represents a macro-nutrient displayed in the recipe details.
class KeyNutrient {
  final String name;
  final String display;

  KeyNutrient({required this.name, required this.display});

  factory KeyNutrient.fromJson(Map<String, dynamic> json) {
    return KeyNutrient(
      name: json['name'] as String? ?? '',
      display: json['display'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'display': display,
    };
  }
}

/// Detailed recipe information extracted from Spoonacular or local offline snapshot.
class RecipeDetail {
  final int id;
  final String title;
  final String? image;
  final int? calories;
  final List<KeyNutrient> keyNutrients;
  final num? healthScore;
  final List<String> didYouKnow;
  final List<String> ingredients;
  final List<String> instructions;
  final List<String> dishTypes;
  final int? servings;
  final int? readyInMinutes;
  final String sourceName;
  final String sourceUrl;

  RecipeDetail({
    required this.id,
    required this.title,
    this.image,
    this.calories,
    this.keyNutrients = const [],
    this.healthScore,
    this.didYouKnow = const [],
    this.ingredients = const [],
    this.instructions = const [],
    this.dishTypes = const [],
    this.servings,
    this.readyInMinutes,
    this.sourceName = 'Spoonacular',
    this.sourceUrl = 'https://spoonacular.com',
  });

  factory RecipeDetail.fromJson(Map<String, dynamic> json) {
    final rawNutrients = json['key_nutrients'];
    final List<KeyNutrient> nutrientsList = [];
    if (rawNutrients is List) {
      for (final item in rawNutrients) {
        if (item is Map<String, dynamic>) {
          nutrientsList.add(KeyNutrient.fromJson(item));
        }
      }
    }

    List<String> parseStringList(dynamic raw) {
      if (raw is List) {
        return raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
      }
      return [];
    }

    return RecipeDetail(
      id: json['id'] as int? ?? 0,
      title: (json['title'] as String?)?.trim().isNotEmpty == true
          ? (json['title'] as String).trim()
          : 'Featured Meal',
      image: json['image'] as String?,
      calories: json['calories'] is num ? (json['calories'] as num).round() : null,
      keyNutrients: nutrientsList,
      healthScore: json['health_score'] as num?,
      didYouKnow: parseStringList(json['did_you_know']),
      ingredients: parseStringList(json['ingredients']),
      instructions: parseStringList(json['instructions']),
      dishTypes: parseStringList(json['dish_types']),
      servings: json['servings'] is num ? (json['servings'] as num).round() : null,
      readyInMinutes: json['ready_in_minutes'] is num ? (json['ready_in_minutes'] as num).round() : null,
      sourceName: (json['source_name'] as String?)?.trim().isNotEmpty == true
          ? json['source_name'] as String
          : 'Spoonacular',
      sourceUrl: (json['source_url'] as String?)?.trim().isNotEmpty == true
          ? json['source_url'] as String
          : 'https://spoonacular.com',
    );
  }
}
