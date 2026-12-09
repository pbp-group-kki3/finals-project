import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

class FakeRequest extends CookieRequest {
  FakeRequest({bool signedIn = true, this.onGet}) {
    loggedIn = signedIn;
    initialized = true;
    headers['cookie'] = 'sessionid=test';
  }

  Future<dynamic> Function(String url)? onGet;
  final List<String> gets = [];

  @override
  Future init() async {
    initialized = true;
  }

  @override
  Future<dynamic> get(String url) async {
    gets.add(url);
    final handler = onGet;
    if (handler == null) {
      return <String, dynamic>{};
    }
    return handler(url);
  }
}

typedef Reply = FutureOr<http.Response> Function(http.Request request);

class FakeBackend {
  final Map<String, Reply> _routes = {};
  final List<http.Request> requests = [];

  void reply(String method, String path, Reply reply) {
    _routes['$method $path'] = reply;
  }

  void json(String method, String path, Object? body, {int status = 200}) {
    reply(method, path, (_) => jsonResponse(body, status: status));
  }

  void sequence(String method, String path, List<Reply> replies) {
    var index = 0;
    reply(method, path, (request) {
      final next = replies[index < replies.length ? index : replies.length - 1];
      index++;
      return next(request);
    });
  }

  List<http.Request> sent(String method, String path) => [
    for (final request in requests)
      if (request.method == method && pathOf(request) == path) request,
  ];

  Future<T> run<T>(Future<T> Function() body) {
    return http.runWithClient(body, () => MockClient(_handle));
  }

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    final reply = _routes['${request.method} ${pathOf(request)}'];
    if (reply == null) {
      return jsonResponse({
        'detail': 'No route for ${request.method} ${pathOf(request)}',
      }, status: 500);
    }
    return reply(request);
  }

  static String pathOf(http.Request request) {
    const prefix = '/api/meal-plans/';
    final path = request.url.path;
    return path.startsWith(prefix) ? path.substring(prefix.length) : path;
  }
}

http.Response jsonResponse(Object? body, {int status = 200}) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Map<String, dynamic> recipeJson(
  int id,
  String title, {
  Map<String, dynamic> extra = const {},
}) {
  return {
    'id': id,
    'title': title,
    'image_url': '',
    'ready_in_minutes': 20,
    'servings': 2,
    'calories': 450,
    'protein': 21.4,
    'carbs': 50.0,
    'fat': 12.4,
    'source_name': 'Spoonacular',
    'source_url': '',
    'labels': ['Halal', 'Vegetarian'],
    ...extra,
  };
}

Map<String, dynamic> recipePageJson(
  List<Map<String, dynamic>> results, {
  int page = 1,
  int? total,
  int? nextPage,
}) {
  return {
    'results': results,
    'page': page,
    'total': total ?? results.length,
    'next_page': nextPage,
  };
}

Map<String, dynamic> formOptionsJson({
  List<String> diets = const [],
  List<String> allergies = const [],
  bool includeSnack = false,
  String startDate = '2026-12-14',
}) {
  return {
    'diets': [
      {'key': 'vegetarian', 'label': 'Vegetarian'},
      {'key': 'vegan', 'label': 'Vegan'},
      {'key': 'pescatarian', 'label': 'Pescatarian'},
      {'key': 'ketogenic', 'label': 'Ketogenic'},
      {'key': 'halal', 'label': 'Halal'},
    ],
    'allergies': [
      {'key': 'gluten', 'label': 'Gluten free'},
      {'key': 'dairy', 'label': 'Dairy free'},
      {'key': 'peanut', 'label': 'Peanuts'},
      {'key': 'tree_nut', 'label': 'Tree nuts'},
      {'key': 'egg', 'label': 'Eggs'},
      {'key': 'seafood', 'label': 'Seafood'},
      {'key': 'soy', 'label': 'Soy'},
      {'key': 'sesame', 'label': 'Sesame'},
    ],
    'meal_types': [
      {'key': '', 'label': 'Any meal'},
      {'key': 'breakfast', 'label': 'Breakfast'},
      {'key': 'lunch', 'label': 'Lunch'},
      {'key': 'dinner', 'label': 'Dinner'},
      {'key': 'snack', 'label': 'Snack'},
    ],
    'days': {'min': 1, 'max': 14, 'default': 7},
    'calorie_goal': {'min': 1000, 'max': 5000, 'default': 2000},
    'defaults': {
      'start_date': startDate,
      'diet': diets,
      'allergies': allergies,
      'include_snack': includeSnack,
    },
  };
}

Map<String, dynamic> planJson({
  int id = 7,
  String name = 'Green week',
  int days = 2,
  List<String> diets = const ['halal'],
  List<String> dietLabels = const ['Halal'],
  List<String> allergies = const ['peanut'],
  bool includeSnack = false,
  int calorieGoal = 2000,
}) {
  return {
    'id': id,
    'name': name,
    'start_date': '2026-12-14',
    'end_date': days == 1 ? '2026-12-14' : '2026-12-15',
    'days': days,
    'diets': diets,
    'diet_labels': dietLabels,
    'allergies': allergies,
    'allergy_labels': ['Peanuts'],
    'include_snack': includeSnack,
    'calorie_goal': calorieGoal,
    'meal_count': days * 3,
  };
}

Map<String, dynamic> mealJson(
  int id,
  String slot,
  Map<String, dynamic> recipe,
) {
  return {
    'id': id,
    'slot': slot,
    'slot_label': '${slot[0].toUpperCase()}${slot.substring(1)}',
    'recipe': recipe,
  };
}

Map<String, dynamic> planDetailJson({
  int id = 7,
  String name = 'Green week',
  String? notice,
  List<Map<String, dynamic>>? schedule,
}) {
  final days =
      schedule ??
      [
        {
          'day': 1,
          'date': '2026-12-14',
          'calories': 1350,
          'meals': [
            mealJson(11, 'breakfast', recipeJson(101, 'Overnight oats')),
            mealJson(12, 'lunch', recipeJson(102, 'Lentil soup')),
            mealJson(
              13,
              'dinner',
              recipeJson(103, 'Veggie curry', extra: {'available': false}),
            ),
          ],
        },
        {
          'day': 2,
          'date': '2026-12-15',
          'calories': 1350,
          'meals': [
            mealJson(21, 'breakfast', recipeJson(201, 'Banana pancakes')),
            mealJson(22, 'lunch', recipeJson(202, 'Tofu bowl')),
            mealJson(23, 'dinner', recipeJson(203, 'Bean chili')),
          ],
        },
      ];
  return {
    ...planJson(id: id, name: name, days: days.length),
    'schedule': days,
    'error': notice,
  };
}

Future<void> pumpMealPlan(
  WidgetTester tester,
  Widget home, {
  CookieRequest? request,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(2400, 7200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    Provider<CookieRequest>.value(
      value: request ?? FakeRequest(),
      child: MaterialApp(key: UniqueKey(), home: home),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}
