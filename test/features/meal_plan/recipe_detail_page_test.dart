import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:spoonfed_mobile/features/meal_plan/models/recipe.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/recipe_detail_page.dart';

import 'meal_plan_test_support.dart';

const launcherChannel = MethodChannel('plugins.flutter.io/url_launcher');

final summary = RecipeSummary.fromJson(recipeJson(101, 'Overnight oats'));

void main() {
  final launched = <String>[];
  var opens = true;

  setUp(() {
    launched.clear();
    opens = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(launcherChannel, (call) async {
          launched.add((call.arguments as Map)['url'] as String);
          return opens;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(launcherChannel, null);
  });

  testWidgets('a recipe shows ingredients, nutrition and steps', (
    tester,
  ) async {
    final backend = FakeBackend()
      ..json('GET', 'recipes/101/', {
        ...recipeJson(101, 'Overnight oats', extra: {'carbs': 50, 'fat': 12.4}),
        'ingredients': ['1 cup oats', '1 cup milk'],
        'steps': ['Mix everything.', 'Chill overnight.'],
      });
    await backend.run(() async {
      await pumpMealPlan(tester, RecipeDetailPage(recipe: summary));

      expect(find.text('Overnight oats'), findsOneWidget);
      expect(
        find.text('20 min  ·  Serves 2  ·  450 kcal per serving'),
        findsOneWidget,
      );
      expect(find.text('Ingredients and nutrition'), findsOneWidget);
      expect(find.text('Ingredients (serves 2)'), findsOneWidget);
      expect(find.text('•  1 cup milk'), findsOneWidget);
      expect(find.text('Nutrition per serving'), findsOneWidget);
      expect(find.text('450 kcal'), findsOneWidget);
      expect(find.text('21.4 g'), findsOneWidget);
      expect(find.text('12.4 g'), findsOneWidget);
      expect(find.text('50 g'), findsOneWidget);
      expect(find.text('2.  Chill overnight.'), findsOneWidget);
    });
  });

  testWidgets('missing details fall back to helpful text and the source link', (
    tester,
  ) async {
    final backend = FakeBackend()
      ..json('GET', 'recipes/5/', {
        'id': 5,
        'title': 'Mystery stew',
        'source_url': 'https://example.com/stew',
        'ingredients': [],
        'steps': [],
      });
    await backend.run(() async {
      await pumpMealPlan(
        tester,
        const RecipeDetailPage(
          recipe: RecipeSummary(id: 5, title: 'Mystery stew'),
        ),
      );

      expect(find.text('Ingredients'), findsOneWidget);
      expect(
        find.text('Ingredient breakdown is not available for this recipe.'),
        findsOneWidget,
      );
      expect(
        find.text('Nutrition details are not available for this recipe.'),
        findsOneWidget,
      );
      expect(
        find.text(
          'This recipe has no step-by-step instructions on Spoonacular.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Read the steps on the original recipe  →'));
      await tester.pumpAndSettle();
      expect(launched, ['https://example.com/stew']);
      expect(find.text("Couldn't open the original recipe."), findsNothing);

      opens = false;
      await tester.tap(find.text('Read the steps on the original recipe  →'));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't open the original recipe."), findsOneWidget);
    });
  });

  testWidgets('a recipe without a source has no link', (tester) async {
    final backend = FakeBackend()
      ..json('GET', 'recipes/5/', {'id': 5, 'title': 'Mystery stew'});
    await backend.run(() async {
      await pumpMealPlan(
        tester,
        const RecipeDetailPage(
          recipe: RecipeSummary(id: 5, title: 'Mystery stew'),
        ),
      );
      expect(
        find.text('Read the steps on the original recipe  →'),
        findsNothing,
      );
    });
  });

  testWidgets('a missing recipe can be retried', (tester) async {
    final backend = FakeBackend()
      ..sequence('GET', 'recipes/101/', [
        (_) => jsonResponse({'detail': 'Not found.'}, status: 404),
        (_) => jsonResponse(recipeJson(101, 'Overnight oats')),
      ]);
    await backend.run(() async {
      await pumpMealPlan(tester, RecipeDetailPage(recipe: summary));
      expect(find.text('That recipe could not be found.'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Ingredients and nutrition'), findsOneWidget);
    });
  });

  testWidgets('answers that arrive after leaving are ignored', (tester) async {
    final loaded = Completer<http.Response>();
    final failed = Completer<http.Response>();
    final backend = FakeBackend()
      ..sequence('GET', 'recipes/101/', [
        (_) => loaded.future,
        (_) => failed.future,
      ]);
    await backend.run(() async {
      await pumpMealPlan(
        tester,
        RecipeDetailPage(recipe: summary),
        settle: false,
      );
      await tester.pumpWidget(const SizedBox());
      loaded.complete(jsonResponse(recipeJson(101, 'Overnight oats')));
      await tester.pump();

      await pumpMealPlan(
        tester,
        RecipeDetailPage(recipe: summary),
        settle: false,
      );
      await tester.pumpWidget(const SizedBox());
      failed.complete(jsonResponse({}, status: 500));
      await tester.pump();
      expect(find.byType(RecipeDetailPage), findsNothing);
    });
  });
}
