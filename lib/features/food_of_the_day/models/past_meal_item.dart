import 'meal_of_the_day.dart';

/// Item in the archive/past meals list (Figma MB42).
class PastMealItem {
  final int id;
  final String date;
  final int recipeId;
  final String? createdAt;
  final String? title;
  final int? readyInMinutes;
  final int? servings;
  final int? calories;
  final String? image;

  PastMealItem({
    required this.id,
    required this.date,
    required this.recipeId,
    this.createdAt,
    this.title,
    this.readyInMinutes,
    this.servings,
    this.calories,
    this.image,
  });

  factory PastMealItem.fromJson(Map<String, dynamic> json) {
    final rawTitle = (json['title'] as String?)?.trim();
    return PastMealItem(
      id: json['id'] as int? ?? 0,
      date: json['date'] as String? ?? '',
      recipeId: json['recipe_id'] as int? ?? 0,
      createdAt: json['created_at'] as String?,
      title: rawTitle != null && rawTitle.isNotEmpty ? rawTitle : null,
      readyInMinutes: json['ready_in_minutes'] is num
          ? (json['ready_in_minutes'] as num).round()
          : null,
      servings: json['servings'] is num ? (json['servings'] as num).round() : null,
      calories: json['calories'] is num ? (json['calories'] as num).round() : null,
      image: json['image'] as String?,
    );
  }
}

/// Payload returned by GET /api/food-of-the-day/
class MealListResponse {
  final MealOfTheDay today;
  final List<PastMealItem> pastMeals;

  MealListResponse({
    required this.today,
    required this.pastMeals,
  });

  factory MealListResponse.fromJson(Map<String, dynamic> json) {
    final todayMap = json['today'] is Map<String, dynamic>
        ? json['today'] as Map<String, dynamic>
        : <String, dynamic>{};

    final rawPast = json['past_meals'];
    final List<PastMealItem> pastList = [];
    if (rawPast is List) {
      for (final item in rawPast) {
        if (item is Map<String, dynamic>) {
          pastList.add(PastMealItem.fromJson(item));
        }
      }
    }

    return MealListResponse(
      today: MealOfTheDay.fromJson(todayMap),
      pastMeals: pastList,
    );
  }
}
