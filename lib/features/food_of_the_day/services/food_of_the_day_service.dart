import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/config/api_config.dart';
import '../models/meal_of_the_day.dart';
import '../models/past_meal_item.dart';
import '../models/meal_comment.dart';
import '../models/saved_meal.dart';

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
  /// Notifies listeners (e.g. Discover banner & FoodOfTheDayPage) when saved state changes.
  static final ValueNotifier<int> mealStateVersion = ValueNotifier<int>(0);

  final CookieRequest request;

  FoodOfTheDayService(this.request);

  String get _baseUrl => ApiConfig.baseUrl;

  String? _extractErrorMessage(Map<String, dynamic> response) {
    if (response.containsKey('error')) {
      return response['error'].toString();
    }
    if (response.containsKey('detail')) {
      final detail = response['detail'].toString();
      if (detail.toLowerCase().contains('credentials') ||
          detail.toLowerCase().contains('authentication')) {
        return 'Please log in to continue.';
      }
      return detail;
    }
    return null;
  }

  /// Fetches today's featured meal and recent past meals (`GET /api/food-of-the-day/`).
  Future<ServiceResult<MealListResponse>> fetchTodayAndPastMeals() async {
    try {
      final url = '$_baseUrl/api/food-of-the-day/';
      final response = await request.get(url);

      if (response is Map<String, dynamic>) {
        if (!response.containsKey('today')) {
          return ServiceResult.fail(
            _extractErrorMessage(response) ?? 'Unexpected response format from server.',
          );
        }
        final parsed = MealListResponse.fromJson(response);
        return ServiceResult.ok(parsed);
      }
      return ServiceResult.fail('Unexpected response format from server.');
    } catch (e) {
      return ServiceResult.fail('Failed to connect to SpoonFeed server: $e');
    }
  }

  /// Fetches full meal details and comments by meal ID (`GET /api/food-of-the-day/{meal_id}/`).
  Future<ServiceResult<MealOfTheDay>> fetchMealDetail(int mealId) async {
    try {
      final url = '$_baseUrl/api/food-of-the-day/$mealId/';
      final response = await request.get(url);

      if (response is Map<String, dynamic>) {
        if (!response.containsKey('id')) {
          return ServiceResult.fail(
            _extractErrorMessage(response) ?? 'Could not load recipe details.',
          );
        }
        final parsed = MealOfTheDay.fromJson(response);
        return ServiceResult.ok(parsed);
      }
      return ServiceResult.fail('Could not load recipe details.');
    } catch (e) {
      return ServiceResult.fail('Network error: $e');
    }
  }

  /// Fetches the authenticated user's saved meals (`GET /api/food-of-the-day/saved/`).
  Future<ServiceResult<List<SavedMeal>>> fetchSavedMeals() async {
    try {
      final url = '$_baseUrl/api/food-of-the-day/saved/';
      final response = await request.get(url);

      if (response is List) {
        final meals = response
            .whereType<Map<String, dynamic>>()
            .map(SavedMeal.fromJson)
            .toList();
        return ServiceResult.ok(meals);
      }
      if (response is Map<String, dynamic>) {
        return ServiceResult.fail(
          _extractErrorMessage(response) ?? 'Please log in to view saved meals.',
          403,
        );
      }
      return ServiceResult.fail('Could not load saved meals.');
    } catch (e) {
      return ServiceResult.fail('Please log in to view saved meals.');
    }
  }

  /// Toggles saving/bookmarking a meal (`POST /api/food-of-the-day/{meal_id}/save/`).
  Future<ServiceResult<bool>> toggleSaveMeal(int mealId, {String? recipeTitle}) async {
    try {
      final url = '$_baseUrl/api/food-of-the-day/$mealId/save/';
      final payload = recipeTitle != null ? {'recipe_title': recipeTitle} : {};
      final response = await request.postJson(url, jsonEncode(payload));

      if (response is Map<String, dynamic>) {
        final err = _extractErrorMessage(response);
        if (err != null) {
          return ServiceResult.fail(err);
        }
        if (response['saved'] is! bool) {
          return ServiceResult.fail('Please log in to save meals.');
        }
        final bool isSaved = response['saved'] as bool;
        final String message = response['message'] as String? ??
            (isSaved ? 'Meal saved to your profile!' : 'Meal removed from your Saved collection.');
        mealStateVersion.value++;
        return ServiceResult.ok(isSaved, message);
      }
      return ServiceResult.fail('Failed to update bookmark.');
    } catch (e) {
      return ServiceResult.fail('Please log in to save meals.');
    }
  }

  /// Posts a new comment on a meal (`POST /api/food-of-the-day/{meal_id}/comments/`).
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
        final err = _extractErrorMessage(response);
        if (err != null) {
          return ServiceResult.fail(err);
        }
        if (response.containsKey('text') && response['text'] is List) {
          final errors = (response['text'] as List).join(' ');
          return ServiceResult.fail(errors);
        }
        if (response['id'] is! int || (response['id'] as int) <= 0) {
          return ServiceResult.fail('Please log in to post a comment.');
        }
        final comment = MealComment.fromJson(response);
        return ServiceResult.ok(comment, 'Comment posted successfully!');
      }
      return ServiceResult.fail('Failed to post comment.');
    } catch (e) {
      return ServiceResult.fail('Please make sure you are logged in to comment.');
    }
  }

  /// Deletes a comment owned by the current user via `CookieRequest.postJson`
  /// so browser/web session credentials are preserved alongside mobile cookies
  /// (`POST /api/food-of-the-day/comments/{comment_id}/`).
  Future<ServiceResult<bool>> deleteComment(int commentId) async {
    try {
      final url = '$_baseUrl/api/food-of-the-day/comments/$commentId/';
      final response = await request.postJson(url, jsonEncode({}));

      if (response is Map<String, dynamic>) {
        final err = _extractErrorMessage(response);
        if (err != null) {
          return ServiceResult.fail(err);
        }
        if (response['deleted'] == true) {
          return ServiceResult.ok(true, 'Comment deleted.');
        }
        return ServiceResult.fail('Failed to delete comment.');
      }
      return ServiceResult.fail('Failed to delete comment.');
    } catch (e) {
      return ServiceResult.fail('Network error while deleting comment: $e');
    }
  }
}
