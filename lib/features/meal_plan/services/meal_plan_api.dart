import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../../../core/config/api_config.dart';
import '../models/json_values.dart';
import '../models/meal_plan.dart';
import '../models/plan_form_options.dart';
import '../models/recipe.dart';

class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  factory ApiException.fromResponse(int statusCode, Object? data) {
    final body = readMap(data);
    final detail = readOptionalString(body['detail']);
    if (statusCode == 401 || statusCode == 403) {
      return ApiException(signedOutMessage, statusCode: statusCode);
    }
    if (statusCode == 404) {
      return ApiException(missingMessage, statusCode: statusCode);
    }
    if (detail != null) {
      return ApiException(detail, statusCode: statusCode);
    }
    if (statusCode == 400 && body.isNotEmpty) {
      final fields = <String, List<String>>{};
      body.forEach((key, value) {
        final messages = value is List
            ? readStrings(value)
            : [readString(value)];
        if (messages.isNotEmpty) {
          fields[key] = messages;
        }
      });
      final general = fields.remove('non_field_errors');
      return ApiException(
        general?.first ?? checkFieldsMessage,
        statusCode: statusCode,
        fieldErrors: fields,
      );
    }
    return ApiException(serverMessage, statusCode: statusCode);
  }

  static const String signedOutMessage =
      'Log in to browse recipes and manage your meal plans.';
  static const String missingMessage =
      "We couldn't find that plan. It may have been deleted.";
  static const String missingRecipeMessage = 'That recipe could not be found.';
  static const String checkFieldsMessage =
      'Check the highlighted fields and try again.';
  static const String serverMessage =
      'Something went wrong on our side. Please try again.';
  static const String offlineMessage =
      "Couldn't reach SpoonFeed. Check your connection and try again.";
  static const String slowMessage =
      'SpoonFeed is taking too long to respond. Please try again.';
  static const String unexpectedMessage =
      'SpoonFeed sent an unexpected response. Please try again.';

  final String message;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;

  bool get signedOut => statusCode == 401 || statusCode == 403;

  bool get notFound => statusCode == 404;

  String? fieldError(String field) {
    final messages = fieldErrors[field];
    return messages == null || messages.isEmpty ? null : messages.first;
  }

  @override
  String toString() => message;
}

class MealPlanApi {
  MealPlanApi(this._request);

  final CookieRequest _request;

  static const Duration _timeout = Duration(seconds: 30);
  static const Duration _slowTimeout = Duration(seconds: 90);

  Future<List<MealPlanSummary>> fetchPlans() async {
    final data = await _send('GET', '');
    if (data is! List) {
      throw const ApiException(ApiException.unexpectedMessage);
    }
    return [for (final item in readMaps(data)) MealPlanSummary.fromJson(item)];
  }

  Future<PlanFormOptions> fetchFormOptions() async {
    return PlanFormOptions.fromJson(_map(await _send('GET', 'form-options/')));
  }

  Future<RecipePage> fetchRecipes(RecipeFilters filters, {int page = 1}) async {
    final query = filters.toQuery();
    if (page > 1) {
      query['page'] = '$page';
    }
    final data = await _send(
      'GET',
      'recipes/',
      query: query,
      timeout: _slowTimeout,
    );
    return RecipePage.fromJson(_map(data));
  }

  Future<RecipeDetail> fetchRecipe(int recipeId) async {
    try {
      final data = await _send(
        'GET',
        'recipes/$recipeId/',
        timeout: _slowTimeout,
      );
      return RecipeDetail.fromJson(_map(data));
    } on ApiException catch (error) {
      if (error.notFound) {
        throw ApiException(
          ApiException.missingRecipeMessage,
          statusCode: error.statusCode,
        );
      }
      rethrow;
    }
  }

  Future<MealPlanDetail> fetchPlan(int planId) async {
    final data = await _send('GET', '$planId/', timeout: _slowTimeout);
    return MealPlanDetail.fromJson(_map(data));
  }

  Future<PlanSaveResult> createPlan(PlanDraft draft) async {
    final data = await _send(
      'POST',
      '',
      body: draft.toJson(),
      timeout: _slowTimeout,
    );
    return PlanSaveResult.fromJson(_map(data));
  }

  Future<PlanSaveResult> updatePlan(int planId, PlanDraft draft) async {
    final data = await _send(
      'PUT',
      '$planId/',
      body: draft.toJson(),
      timeout: _slowTimeout,
    );
    return PlanSaveResult.fromJson(_map(data));
  }

  Future<void> deletePlan(int planId) async {
    await _send('DELETE', '$planId/');
  }

  Future<ReplacementChoices> fetchReplacements(
    int planId,
    int mealId, {
    int round = 0,
  }) async {
    final data = await _send(
      'GET',
      '$planId/meals/$mealId/options/',
      query: round > 0 ? {'round': '$round'} : null,
      timeout: _slowTimeout,
    );
    return ReplacementChoices.fromJson(_map(data));
  }

  Future<ReplacedMeal> replaceMeal(int planId, int mealId, int recipeId) async {
    final data = await _send(
      'POST',
      '$planId/meals/$mealId/replace/',
      body: {'recipe_id': recipeId},
      timeout: _slowTimeout,
    );
    return ReplacedMeal.fromJson(_map(data));
  }

  Map<String, dynamic> _map(Object? data) {
    if (data is! Map) {
      throw const ApiException(ApiException.unexpectedMessage);
    }
    return readMap(data);
  }

  Uri _uri(String path, Map<String, String>? query) {
    var base = ApiConfig.baseUrl;
    while (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    final uri = Uri.parse('$base/api/meal-plans/$path');
    if (query == null || query.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: query);
  }

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, Object?>? body,
    Duration timeout = _timeout,
  }) async {
    final client = http.Client();
    if (kIsWeb) {
      (client as dynamic).withCredentials = true;
    }
    try {
      await _request.init();
      final request = http.Request(method, _uri(path, query));
      request.headers.addAll(_request.headers);
      request.headers['Accept'] = 'application/json';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json; charset=utf-8';
        request.body = jsonEncode(body);
      }
      final streamed = await client.send(request).timeout(timeout);
      final response = await http.Response.fromStream(
        streamed,
      ).timeout(timeout);
      return _read(response);
    } on TimeoutException {
      throw const ApiException(ApiException.slowMessage);
    } on http.ClientException {
      throw const ApiException(ApiException.offlineMessage);
    } on ApiException {
      rethrow;
    } on Exception {
      throw const ApiException(ApiException.unexpectedMessage);
    } finally {
      client.close();
    }
  }

  Object? _read(http.Response response) {
    final text = utf8.decode(response.bodyBytes, allowMalformed: true).trim();
    Object? data;
    var parsed = text.isEmpty;
    if (text.isNotEmpty) {
      try {
        data = jsonDecode(text);
        parsed = true;
      } on FormatException {
        data = null;
      }
    }
    final status = response.statusCode;
    if (status >= 200 && status < 300) {
      if (!parsed) {
        throw ApiException(ApiException.unexpectedMessage, statusCode: status);
      }
      return data;
    }
    throw ApiException.fromResponse(status, data);
  }
}
