import 'recipe_detail.dart';

/// Represents a user's bookmarked recipe snapshot returned by `/api/food-of-the-day/saved/`.
class SavedMeal {
  final int id;
  final int? mealId;
  final int recipeId;
  final String recipeTitle;
  final RecipeDetail? snapshot;
  final DateTime? createdAt;

  SavedMeal({
    required this.id,
    this.mealId,
    required this.recipeId,
    required this.recipeTitle,
    this.snapshot,
    this.createdAt,
  });

  factory SavedMeal.fromJson(Map<String, dynamic> json) {
    RecipeDetail? snapshotDetail;
    final rawSnap = json['snapshot_data'];
    if (rawSnap is Map<String, dynamic> && rawSnap.isNotEmpty) {
      snapshotDetail = RecipeDetail.fromJson(rawSnap);
    }

    DateTime? parsedDate;
    if (json['created_at'] != null) {
      parsedDate = DateTime.tryParse(json['created_at'].toString());
    }

    final rawTitle = (json['recipe_title'] as String?)?.trim();
    final fallbackTitle = snapshotDetail?.title;

    return SavedMeal(
      id: json['id'] as int? ?? 0,
      mealId: json['meal_id'] as int?,
      recipeId: json['recipe_id'] as int? ?? 0,
      recipeTitle: (rawTitle != null && rawTitle.isNotEmpty)
          ? rawTitle
          : (fallbackTitle ?? 'Saved Meal'),
      snapshot: snapshotDetail,
      createdAt: parsedDate,
    );
  }
}
