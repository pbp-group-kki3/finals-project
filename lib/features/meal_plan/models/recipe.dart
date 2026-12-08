import 'json_values.dart';

class RecipeSummary {
  const RecipeSummary({
    required this.id,
    required this.title,
    this.imageUrl = '',
    this.readyInMinutes,
    this.servings,
    this.calories,
    this.protein,
    this.carbs,
    this.fat,
    this.sourceName = '',
    this.sourceUrl = '',
    this.labels = const [],
    this.available = true,
  });

  factory RecipeSummary.fromJson(Map<String, dynamic> json) {
    return RecipeSummary(
      id: readInt(json['id']) ?? 0,
      title: readString(json['title']),
      imageUrl: readString(json['image_url']),
      readyInMinutes: readInt(json['ready_in_minutes']),
      servings: readInt(json['servings']),
      calories: readInt(json['calories']),
      protein: readDouble(json['protein']),
      carbs: readDouble(json['carbs']),
      fat: readDouble(json['fat']),
      sourceName: readString(json['source_name']),
      sourceUrl: readString(json['source_url']),
      labels: readStrings(json['labels']),
      available: json.containsKey('available')
          ? readBool(json['available'])
          : true,
    );
  }

  final int id;
  final String title;
  final String imageUrl;
  final int? readyInMinutes;
  final int? servings;
  final int? calories;
  final double? protein;
  final double? carbs;
  final double? fat;
  final String sourceName;
  final String sourceUrl;
  final List<String> labels;
  final bool available;
}

class ReplacementOption {
  const ReplacementOption({required this.recipe, this.inPlan = false});

  factory ReplacementOption.fromJson(Map<String, dynamic> json) {
    return ReplacementOption(
      recipe: RecipeSummary.fromJson(json),
      inPlan: readBool(json['in_plan']),
    );
  }

  final RecipeSummary recipe;
  final bool inPlan;
}

class RecipePage {
  const RecipePage({
    required this.results,
    required this.page,
    required this.total,
    this.nextPage,
  });

  factory RecipePage.fromJson(Map<String, dynamic> json) {
    final results = [
      for (final item in readMaps(json['results']))
        RecipeSummary.fromJson(item),
    ];
    return RecipePage(
      results: results,
      page: readInt(json['page']) ?? 1,
      total: readInt(json['total']) ?? results.length,
      nextPage: readInt(json['next_page']),
    );
  }

  final List<RecipeSummary> results;
  final int page;
  final int total;
  final int? nextPage;
}

class RecipeFilters {
  const RecipeFilters({
    this.query = '',
    this.meal = '',
    this.diet = '',
    this.maxCalories,
    this.maxMinutes,
    this.glutenFree = false,
    this.dairyFree = false,
    this.sustainable = false,
  });

  final String query;
  final String meal;
  final String diet;
  final int? maxCalories;
  final int? maxMinutes;
  final bool glutenFree;
  final bool dairyFree;
  final bool sustainable;

  Map<String, String> toQuery() {
    final text = query.trim();
    return {
      if (text.isNotEmpty) 'q': text,
      if (meal.isNotEmpty) 'meal': meal,
      if (diet.isNotEmpty) 'diet': diet,
      if (maxCalories != null) 'max_calories': '$maxCalories',
      if (maxMinutes != null) 'max_minutes': '$maxMinutes',
      if (glutenFree) 'gluten_free': 'true',
      if (dairyFree) 'dairy_free': 'true',
      if (sustainable) 'sustainable': 'true',
    };
  }
}

class RecipeDetail {
  const RecipeDetail({
    required this.recipe,
    this.ingredients = const [],
    this.steps = const [],
  });

  factory RecipeDetail.fromJson(Map<String, dynamic> json) {
    return RecipeDetail(
      recipe: RecipeSummary.fromJson(json),
      ingredients: [
        for (final item in readStrings(json['ingredients']))
          if (item.trim().isNotEmpty) item.trim(),
      ],
      steps: [
        for (final item in readStrings(json['steps']))
          if (item.trim().isNotEmpty) item.trim(),
      ],
    );
  }

  final RecipeSummary recipe;
  final List<String> ingredients;
  final List<String> steps;
}
