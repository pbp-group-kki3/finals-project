import 'meal_of_the_day.dart';

/// Item in the archive/past meals list.
class PastMealItem {
  final int id;
  final String date;
  final int recipeId;
  final String? createdAt;

  PastMealItem({
    required this.id,
    required this.date,
    required this.recipeId,
    this.createdAt,
  });

  factory PastMealItem.fromJson(Map<String, dynamic> json) {
    return PastMealItem(
      id: json['id'] as int? ?? 0,
      date: json['date'] as String? ?? '',
      recipeId: json['recipe_id'] as int? ?? 0,
      createdAt: json['created_at'] as String?,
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
