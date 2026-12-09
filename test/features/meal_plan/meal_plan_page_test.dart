import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:spoonfed_mobile/core/widgets/mobile_layouts.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_navigation.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/create_plan_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/meal_plan_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/my_plans_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/recipe_detail_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/services/meal_plan_api.dart';

import 'meal_plan_test_support.dart';

final firstPage = recipePageJson(
  [
    recipeJson(101, 'Overnight oats'),
    recipeJson(102, 'Lentil soup'),
    recipeJson(103, 'Veggie curry', extra: {'available': false}),
  ],
  total: 40,
  nextPage: 2,
);

final secondPage = recipePageJson(
  [recipeJson(104, 'Bean chili')],
  page: 2,
  total: 40,
);

FakeBackend recipesBackend() {
  return FakeBackend()
    ..json('GET', 'form-options/', formOptionsJson())
    ..reply(
      'GET',
      'recipes/',
      (request) => jsonResponse(
        request.url.queryParameters['page'] == '2' ? secondPage : firstPage,
      ),
    );
}

void main() {
  testWidgets('the Recipes tab lists recipes and loads more', (tester) async {
    final more = Completer<http.Response>();
    final backend = recipesBackend()
      ..reply(
        'GET',
        'recipes/',
        (request) => request.url.queryParameters['page'] == '2'
            ? more.future
            : jsonResponse(firstPage),
      );
    await backend.run(() async {
      await pumpMealPlan(tester, const Scaffold(body: MealPlanPage()));

      expect(find.text('Recipes'), findsOneWidget);
      expect(find.text('Meal of the Day'), findsOneWidget);
      expect(find.text('3 of 40 recipes match your filters.'), findsOneWidget);
      expect(find.text('Overnight oats'), findsOneWidget);

      await tester.tap(find.text('Load more recipes'));
      await tester.tap(find.text('Load more recipes'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      more.complete(jsonResponse(secondPage));
      await tester.pumpAndSettle();

      expect(find.text('Bean chili'), findsOneWidget);
      expect(find.text('4 of 40 recipes match your filters.'), findsOneWidget);
      expect(find.text('Load more recipes'), findsNothing);
      expect(backend.sent('GET', 'recipes/'), hasLength(2));

      await tester.tap(find.text('Meal of the Day'));
      await tester.pumpAndSettle();
      expect(find.text('Overnight oats'), findsOneWidget);
    });
  });

  testWidgets('a failed load more keeps the list and explains why', (
    tester,
  ) async {
    final backend = recipesBackend()
      ..reply(
        'GET',
        'recipes/',
        (request) => request.url.queryParameters['page'] == '2'
            ? jsonResponse({}, status: 500)
            : jsonResponse(firstPage),
      );
    await backend.run(() async {
      await pumpMealPlan(tester, const Scaffold(body: MealPlanPage()));
      await tester.tap(find.text('Load more recipes'));
      await tester.pumpAndSettle();

      expect(find.text(ApiException.serverMessage), findsOneWidget);
      expect(find.text('Load more recipes'), findsOneWidget);
      expect(find.text('Overnight oats'), findsOneWidget);
    });
  });

  testWidgets('tapping a recipe opens its details', (tester) async {
    final backend = recipesBackend()
      ..json('GET', 'recipes/101/', {
        ...recipeJson(101, 'Overnight oats'),
        'ingredients': ['1 cup oats'],
        'steps': ['Soak overnight.'],
      });
    await backend.run(() async {
      await pumpMealPlan(tester, const Scaffold(body: MealPlanPage()));
      await tester.tap(find.text('Veggie curry'));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeDetailPage), findsNothing);

      await tester.tap(find.text('Overnight oats'));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeDetailPage), findsOneWidget);
      expect(find.text('•  1 cup oats'), findsOneWidget);

      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeDetailPage), findsNothing);
    });
  });

  testWidgets('filters open a results page that can be refined and reset', (
    tester,
  ) async {
    final backend = recipesBackend();
    await backend.run(() async {
      await pumpMealPlan(tester, const Scaffold(body: MealPlanPage()));

      await tester.enterText(find.byType(TextField).at(0), 'oats');
      await tester.tap(find.text('Any meal  ▾'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Breakfast'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No preference  ▾'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vegan'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), '600');
      await tester.enterText(find.byType(TextField).at(2), '30');
      await tester.tap(find.text('Gluten free'));
      await tester.tap(find.text('Dairy free'));
      await tester.tap(find.text('Sustainable'));
      await tester.pump();
      await tester.tap(find.text('Apply filters'));
      await tester.pumpAndSettle();

      expect(find.byType(FilteredRecipesPage), findsOneWidget);
      expect(
        find.text(
          '3 recipes shown · “oats” · Breakfast · Vegan · Max 600 kcal · '
          'Max 30 min · Gluten free · Dairy free · Sustainable',
        ),
        findsOneWidget,
      );
      expect(backend.requests.last.url.queryParameters, {
        'q': 'oats',
        'meal': 'breakfast',
        'diet': 'vegan',
        'max_calories': '600',
        'max_minutes': '30',
        'gluten_free': 'true',
        'dairy_free': 'true',
        'sustainable': 'true',
      });
      expect(find.text('Meal of the Day'), findsNothing);

      await tester.enterText(find.byType(TextField).at(0), 'soup');
      await tester.tap(find.text('Apply filters'));
      await tester.pumpAndSettle();
      expect(backend.requests.last.url.queryParameters['q'], 'soup');

      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('3 recipes shown'), findsOneWidget);
      expect(backend.requests.last.url.hasQuery, isFalse);

      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(FilteredRecipesPage), findsNothing);
      expect(find.text('oats'), findsNothing);
      expect(find.text('3 of 40 recipes match your filters.'), findsOneWidget);
    });
  });

  testWidgets('empty filters reload in place and reset clears the form', (
    tester,
  ) async {
    final backend = recipesBackend();
    await backend.run(() async {
      await pumpMealPlan(tester, const Scaffold(body: MealPlanPage()));

      await tester.tap(find.text('Apply filters'));
      await tester.tap(find.text('Apply filters'));
      await tester.pumpAndSettle();
      expect(find.byType(FilteredRecipesPage), findsNothing);
      expect(backend.sent('GET', 'recipes/'), hasLength(3));
      expect(find.text('3 of 40 recipes match your filters.'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(1), '600');
      await tester.tap(find.text('Gluten free'));
      await tester.pump();
      await tester.tap(find.text('Reset'));
      await tester.pump();
      expect(find.text('600'), findsNothing);
      expect(find.text('✓ Gluten free'), findsNothing);
      expect(backend.sent('GET', 'recipes/'), hasLength(3));
    });
  });

  testWidgets(
    'signed-out visitors get a login prompt that follows the session',
    (tester) async {
      final request = FakeRequest(signedIn: false);
      final destinations = <PrimaryDestination>[];
      var signedIn = false;
      final backend = recipesBackend()
        ..reply(
          'GET',
          'recipes/',
          (_) => signedIn
              ? jsonResponse(firstPage)
              : jsonResponse({'detail': 'Not signed in.'}, status: 403),
        );
      await backend.run(() async {
        await pumpMealPlan(
          tester,
          SpoonFeedPrimaryLayout(
            selected: PrimaryDestination.mealPlan,
            onSelected: destinations.add,
            child: const MealPlanPage(),
          ),
          request: request,
        );

        expect(find.text('Meal Plan'), findsWidgets);
        expect(find.text('Plan your meals, your way.'), findsOneWidget);
        await tester.tap(find.text('Log in'));
        await tester.tap(find.text('Sign up'));
        expect(destinations, [
          PrimaryDestination.profile,
          PrimaryDestination.profile,
        ]);

        signedIn = true;
        request.loggedIn = true;
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.text('Plan your meals, your way.'), findsNothing);
        expect(find.text('Overnight oats'), findsOneWidget);

        signedIn = false;
        request.loggedIn = false;
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.text('Plan your meals, your way.'), findsOneWidget);
      });
    },
  );

  testWidgets('load errors can be retried and empty results explain why', (
    tester,
  ) async {
    final backend = FakeBackend()
      ..json('GET', 'form-options/', {}, status: 500)
      ..sequence('GET', 'recipes/', [
        (_) => jsonResponse({}, status: 500),
        (_) => jsonResponse(recipePageJson([])),
      ]);
    await backend.run(() async {
      await pumpMealPlan(tester, const Scaffold(body: MealPlanPage()));
      expect(find.text(ApiException.serverMessage), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('No matching recipes'), findsOneWidget);
      expect(
        find.text('Try a different search or reset the recipe filters.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('the plan buttons open My plans and Create meal plan', (
    tester,
  ) async {
    final backend = recipesBackend()..json('GET', '', []);
    await backend.run(() async {
      await pumpMealPlan(tester, const Scaffold(body: MealPlanPage()));

      await tester.tap(find.text('My plans'));
      await tester.pumpAndSettle();
      expect(find.byType(MyPlansPage), findsOneWidget);
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create meal plan'));
      await tester.pumpAndSettle();
      expect(find.byType(CreatePlanPage), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(CreatePlanPage), findsNothing);
    });
  });

  testWidgets('answers that arrive after leaving the tab are ignored', (
    tester,
  ) async {
    final options = Completer<http.Response>();
    final more = Completer<http.Response>();
    final backend = FakeBackend()
      ..reply('GET', 'form-options/', (_) => options.future)
      ..reply(
        'GET',
        'recipes/',
        (request) => request.url.queryParameters['page'] == '2'
            ? more.future
            : jsonResponse(firstPage),
      );
    await backend.run(() async {
      await pumpMealPlan(tester, const Scaffold(body: MealPlanPage()));
      await tester.tap(find.text('Load more recipes'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      options.complete(jsonResponse(formOptionsJson()));
      more.complete(jsonResponse(secondPage));
      await tester.pump();
      expect(find.text('Bean chili'), findsNothing);
    });
  });
}
