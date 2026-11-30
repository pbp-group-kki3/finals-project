import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/config/api_config.dart';
import '../models/meal_of_the_day.dart';
import '../models/past_meal_item.dart';
import '../models/meal_comment.dart';

/// Result envelope for API operations providing success flag and human-readable feedback.
class ServiceResult<T> {
  final bool success;
  final T? data;
  final String? message;
  final int? statusCode;

  ServiceResult({
    required this.success,
    this.data,
    this.message,
    this.statusCode,
  });

  factory ServiceResult.ok(T data, [String? message]) => ServiceResult(
        success: true,
        data: data,
        message: message,
      );

  factory ServiceResult.fail(String message, [int? statusCode]) =>
      ServiceResult(
        success: false,
        message: message,
        statusCode: statusCode,
      );
}

class FoodOfTheDayService {
  final CookieRequest request;

  FoodOfTheDayService(this.request);

  String get _baseUrl => ApiConfig.baseUrl;

  /// Fetches today's featured meal and recent past meals (GET /api/food-of-the-day/).
  Future<ServiceResult<MealListResponse>> fetchTodayAndPastMeals() async {
    try {
      final url = '$_baseUrl/api/food-of-the-day/';
      final response = await request.get(url);

      if (response is Map<String, dynamic>) {
        final parsed = MealListResponse.fromJson(response);
        return ServiceResult.ok(parsed);
      }
      return ServiceResult.fail('Unexpected response format from server.');
    } catch (e) {
      return ServiceResult.fail('Failed to connect to SpoonFeed server: $e');
    }
  }

  /// Fetches full meal details and comments by meal ID (GET `/api/food-of-the-day/{meal_id}/`).
  Future<ServiceResult<MealOfTheDay>> fetchMealDetail(int mealId) async {
    try {
      final url = '$_baseUrl/api/food-of-the-day/$mealId/';
      final response = await request.get(url);

      if (response is Map<String, dynamic>) {
        final parsed = MealOfTheDay.fromJson(response);
        return ServiceResult.ok(parsed);
      }
      return ServiceResult.fail('Could not load recipe details.');
    } catch (e) {
      return ServiceResult.fail('Network error: $e');
    }
  }

  /// Toggles saving/bookmarking a meal (POST `/api/food-of-the-day/{meal_id}/save/`).
  Future<ServiceResult<bool>> toggleSaveMeal(int mealId, {String? recipeTitle}) async {
    try {
      final url = '$_baseUrl/api/food-of-the-day/$mealId/save/';
      final payload = recipeTitle != null ? {'recipe_title': recipeTitle} : {};
      final response = await request.postJson(url, jsonEncode(payload));

      if (response is Map<String, dynamic>) {
        final bool isSaved = response['saved'] as bool? ?? false;
        final String message = response['message'] as String? ??
            (isSaved ? 'Meal saved!' : 'Meal removed from saved.');
        return ServiceResult.ok(isSaved, message);
      }
      return ServiceResult.fail('Failed to update bookmark.');
    } catch (e) {
      return ServiceResult.fail('Please log in to save meals.');
    }
  }

  /// Posts a new comment on a meal (POST `/api/food-of-the-day/{meal_id}/comments/`).
  Future<ServiceResult<MealComment>> postComment(int mealId, String text) async {
    final trimmed = text.trim();
    if (trimmed.length < 2) {
      return ServiceResult.fail('Comment must be at least 2 characters long.');
    }
    if (trimmed.length > 1000) {
      return ServiceResult.fail('Comment cannot exceed 1000 characters.');
    }

    try {
      final url = '$_baseUrl/api/food-of-the-day/$mealId/comments/';
      final response = await request.postJson(url, jsonEncode({'text': trimmed}));

      if (response is Map<String, dynamic>) {
        if (response.containsKey('error')) {
          return ServiceResult.fail(response['error'].toString());
        }
        if (response.containsKey('text') && response['text'] is List) {
          final errors = (response['text'] as List).join(' ');
          return ServiceResult.fail(errors);
        }
        final comment = MealComment.fromJson(response);
        return ServiceResult.ok(comment, 'Comment posted successfully!');
      }
      return ServiceResult.fail('Failed to post comment.');
    } catch (e) {
      return ServiceResult.fail('Error posting comment: Please make sure you are logged in.');
    }
  }

  /// Deletes a comment owned by the current user (DELETE `/api/food-of-the-day/comments/{comment_id}/`).
  Future<ServiceResult<bool>> deleteComment(int commentId) async {
    try {
      await request.init();
      final url = Uri.parse('$_baseUrl/api/food-of-the-day/comments/$commentId/');
      final res = await http.delete(url, headers: request.headers);

      if (res.statusCode == 200 || res.statusCode == 204) {
        return ServiceResult.ok(true, 'Comment deleted.');
      } else if (res.statusCode == 403 || res.statusCode == 401) {
        return ServiceResult.fail('You are not authorized to delete this comment.');
      }
      return ServiceResult.fail('Failed to delete comment.');
    } catch (e) {
      return ServiceResult.fail('Network error while deleting comment: $e');
    }
  }
}
