import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:spoonfed_mobile/features/meal_plan/models/meal_plan.dart';
import 'package:spoonfed_mobile/features/meal_plan/models/recipe.dart';
import 'package:spoonfed_mobile/features/meal_plan/services/meal_plan_api.dart';

import 'meal_plan_test_support.dart';

Matcher throwsApi(String message, {int? status}) {
  return throwsA(
    isA<ApiException>()
        .having((error) => error.message, 'message', message)
        .having((error) => error.statusCode, 'statusCode', status),
  );
}

void main() {
  group('ApiException.fromResponse', () {
    test('maps session and missing responses', () {
      final unauthorized = ApiException.fromResponse(401, {'detail': 'No.'});
      expect(unauthorized.message, ApiException.signedOutMessage);
      expect(unauthorized.signedOut, isTrue);
      expect(ApiException.fromResponse(403, null).signedOut, isTrue);
      final missing = ApiException.fromResponse(404, null);
      expect(missing.message, ApiException.missingMessage);
      expect(missing.notFound, isTrue);
      expect(missing.signedOut, isFalse);
    });

    test('uses the server detail when there is one', () {
      final error = ApiException.fromResponse(429, {'detail': 'Slow down.'});
      expect(error.message, 'Slow down.');
      expect(error.toString(), 'Slow down.');
    });

    test('collects field errors from a bad request', () {
      final error = ApiException.fromResponse(400, {
        'name': ['Too long.', 'Bad.'],
        'days': 'Too many.',
        'diet': [],
        'non_field_errors': ['Plan limit reached.'],
      });
      expect(error.message, 'Plan limit reached.');
      expect(error.fieldError('name'), 'Too long.');
      expect(error.fieldError('days'), 'Too many.');
      expect(error.fieldError('diet'), isNull);
      expect(error.fieldError('calorie_goal'), isNull);
      expect(error.fieldErrors.containsKey('non_field_errors'), isFalse);

      final fieldsOnly = ApiException.fromResponse(400, {
        'name': ['Required.'],
      });
      expect(fieldsOnly.message, ApiException.checkFieldsMessage);
    });

    test('falls back to the generic server message', () {
      expect(
        ApiException.fromResponse(400, null).message,
        ApiException.serverMessage,
      );
      expect(
        ApiException.fromResponse(500, 'oops').message,
        ApiException.serverMessage,
      );
    });
  });

  group('MealPlanApi', () {
    late FakeBackend backend;
    late MealPlanApi api;

    setUp(() {
      backend = FakeBackend();
      api = MealPlanApi(FakeRequest());
    });

    test('fetches plans with the session cookie', () async {
      backend.json('GET', '', [planJson(), planJson(id: 8, name: 'Lean week')]);
      final plans = await backend.run(api.fetchPlans);
      expect(plans.map((plan) => plan.name), ['Green week', 'Lean week']);
      final request = backend.requests.single;
      expect(request.url.toString(), 'http://localhost:8000/api/meal-plans/');
      expect(request.headers['cookie'], 'sessionid=test');
      expect(request.headers['Accept'], 'application/json');
    });

    test('rejects a plan list that is not a list', () async {
      backend.json('GET', '', {'results': []});
      await expectLater(
        backend.run(api.fetchPlans),
        throwsApi(ApiException.unexpectedMessage),
      );
    });

    test('fetches form options', () async {
      backend.json('GET', 'form-options/', formOptionsJson(diets: ['vegan']));
      final options = await backend.run(api.fetchFormOptions);
      expect(options.defaults.diets, ['vegan']);
    });

    test('fetches recipes with filters and pages', () async {
      backend.json(
        'GET',
        'recipes/',
        recipePageJson([recipeJson(1, 'Oats')], page: 2, total: 9, nextPage: 3),
      );
      final page = await backend.run(
        () => api.fetchRecipes(
          const RecipeFilters(query: 'oats', glutenFree: true),
          page: 2,
        ),
      );
      expect(page.results.single.title, 'Oats');
      expect(page.nextPage, 3);
      expect(backend.requests.single.url.queryParameters, {
        'q': 'oats',
        'gluten_free': 'true',
        'page': '2',
      });

      await backend.run(() => api.fetchRecipes(const RecipeFilters()));
      expect(backend.requests.last.url.hasQuery, isFalse);
    });

    test('fetches a recipe and explains a missing one', () async {
      backend.json('GET', 'recipes/5/', {
        ...recipeJson(5, 'Curry'),
        'ingredients': ['1 onion'],
        'steps': ['Cook.'],
      });
      final detail = await backend.run(() => api.fetchRecipe(5));
      expect(detail.ingredients, ['1 onion']);

      backend.json('GET', 'recipes/6/', {'detail': 'Not found.'}, status: 404);
      await expectLater(
        backend.run(() => api.fetchRecipe(6)),
        throwsApi(ApiException.missingRecipeMessage, status: 404),
      );

      backend.json('GET', 'recipes/7/', {}, status: 500);
      await expectLater(
        backend.run(() => api.fetchRecipe(7)),
        throwsApi(ApiException.serverMessage, status: 500),
      );
    });

    test('fetches one plan', () async {
      backend.json('GET', '7/', planDetailJson());
      final detail = await backend.run(() => api.fetchPlan(7));
      expect(detail.schedule, hasLength(2));
    });

    test('creates and updates plans with a JSON body', () async {
      final draft = PlanDraft(
        name: 'Green week',
        startDate: DateTime(2026, 12, 14),
        days: 2,
        diets: const ['halal'],
      );
      backend.json('POST', '', {...planJson(), 'warning': 'Few recipes.'});
      final created = await backend.run(() => api.createPlan(draft));
      expect(created.warning, 'Few recipes.');
      final post = backend.requests.single;
      expect(post.headers['Content-Type'], 'application/json; charset=utf-8');
      expect(jsonDecode(post.body), draft.toJson());

      backend.json('PUT', '7/', planJson(name: 'Lean week'));
      final updated = await backend.run(() => api.updatePlan(7, draft));
      expect(updated.plan.name, 'Lean week');
      expect(backend.requests.last.method, 'PUT');
    });

    test('deletes a plan that answers with no content', () async {
      backend.reply('DELETE', '7/', (_) => http.Response('', 204));
      await backend.run(() => api.deletePlan(7));
      expect(backend.sent('DELETE', '7/'), hasLength(1));
    });

    test('fetches replacement rounds and replaces a meal', () async {
      backend.json('GET', '7/meals/11/options/', {
        'current': recipeJson(101, 'Overnight oats'),
        'options': [recipeJson(301, 'Chia pudding')],
        'next_round': 1,
      });
      final first = await backend.run(() => api.fetchReplacements(7, 11));
      expect(first.options.single.recipe.title, 'Chia pudding');
      expect(backend.requests.last.url.hasQuery, isFalse);
      await backend.run(() => api.fetchReplacements(7, 11, round: 2));
      expect(backend.requests.last.url.queryParameters, {'round': '2'});

      backend.json('POST', '7/meals/11/replace/', {
        'id': 11,
        'day': 1,
        'slot': 'breakfast',
        'recipe': recipeJson(301, 'Chia pudding'),
      });
      final replaced = await backend.run(() => api.replaceMeal(7, 11, 301));
      expect(replaced.recipe.title, 'Chia pudding');
      expect(jsonDecode(backend.requests.last.body), {'recipe_id': 301});
    });

    test('rejects responses that are not what the screen expects', () async {
      backend.json('GET', 'form-options/', ['not', 'a', 'map']);
      await expectLater(
        backend.run(api.fetchFormOptions),
        throwsApi(ApiException.unexpectedMessage),
      );

      backend.reply('GET', '7/', (_) => http.Response('<html>', 200));
      await expectLater(
        backend.run(() => api.fetchPlan(7)),
        throwsApi(ApiException.unexpectedMessage, status: 200),
      );

      backend.reply('GET', '8/', (_) => http.Response('<html>', 502));
      await expectLater(
        backend.run(() => api.fetchPlan(8)),
        throwsApi(ApiException.serverMessage, status: 502),
      );
    });

    test('maps network failures to friendly messages', () async {
      backend.reply('GET', '1/', (_) => throw TimeoutException('slow'));
      await expectLater(
        backend.run(() => api.fetchPlan(1)),
        throwsApi(ApiException.slowMessage),
      );

      backend.reply('GET', '2/', (_) => throw http.ClientException('down'));
      await expectLater(
        backend.run(() => api.fetchPlan(2)),
        throwsApi(ApiException.offlineMessage),
      );

      backend.reply('GET', '3/', (_) => throw const FormatException('bad'));
      await expectLater(
        backend.run(() => api.fetchPlan(3)),
        throwsApi(ApiException.unexpectedMessage),
      );
    });
  });
}
