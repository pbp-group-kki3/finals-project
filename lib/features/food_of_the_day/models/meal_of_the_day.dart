import 'recipe_detail.dart';
import 'meal_comment.dart';

/// Representation of a daily featured meal in SpoonFeed.
class MealOfTheDay {
  final int id;
  final String date;
  final int recipeId;
  final bool isToday;
  final bool isSaved;
  final RecipeDetail? recipe;
  final String? errorMessage;
  final List<MealComment> comments;

  MealOfTheDay({
    required this.id,
    required this.date,
    required this.recipeId,
    this.isToday = false,
    this.isSaved = false,
    this.recipe,
    this.errorMessage,
    this.comments = const [],
  });

  MealOfTheDay copyWith({
    int? id,
    String? date,
    int? recipeId,
    bool? isToday,
    bool? isSaved,
    RecipeDetail? recipe,
    String? errorMessage,
    List<MealComment>? comments,
  }) {
    return MealOfTheDay(
      id: id ?? this.id,
      date: date ?? this.date,
      recipeId: recipeId ?? this.recipeId,
      isToday: isToday ?? this.isToday,
      isSaved: isSaved ?? this.isSaved,
      recipe: recipe ?? this.recipe,
      errorMessage: errorMessage ?? this.errorMessage,
      comments: comments ?? this.comments,
    );
  }

  factory MealOfTheDay.fromJson(Map<String, dynamic> json) {
    RecipeDetail? recipeObj;
    if (json['recipe'] is Map<String, dynamic>) {
      recipeObj = RecipeDetail.fromJson(json['recipe'] as Map<String, dynamic>);
    }

    final rawComments = json['comments'];
    final List<MealComment> commentList = [];
    if (rawComments is List) {
      for (final item in rawComments) {
        if (item is Map<String, dynamic>) {
          commentList.add(MealComment.fromJson(item));
        }
      }
    }

    return MealOfTheDay(
      id: json['id'] as int? ?? 0,
      date: json['date'] as String? ?? '',
      recipeId: json['recipe_id'] as int? ?? 0,
      isToday: json['is_today'] as bool? ?? false,
      isSaved: json['is_saved'] as bool? ?? false,
      recipe: recipeObj,
      errorMessage: json['error_message'] as String?,
      comments: commentList,
    );
  }
}
