import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:spoonfed_mobile/core/widgets/mobile_chips.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/edit_plan_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/meal_replaced_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/my_plans_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/plan_detail_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/plan_updated_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/recipe_detail_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/replace_meal_sheet.dart';
import 'package:spoonfed_mobile/features/meal_plan/services/meal_plan_api.dart';
import 'package:spoonfed_mobile/features/meal_plan/widgets/cards.dart';

import 'meal_plan_test_support.dart';

const recipeTitles = {
  301: 'Chia pudding',
  302: 'Granola bowl',
  303: 'Avocado toast',
};

final firstRound = {
  'current': recipeJson(101, 'Overnight oats'),
  'options': [recipeJson(301, 'Chia pudding'), recipeJson(302, 'Granola bowl')],
  'next_round': 1,
};

final secondRound = {
  'current': recipeJson(101, 'Overnight oats'),
  'options': [recipeJson(303, 'Avocado toast')],
  'next_round': 1,
};

FakeBackend detailBackend() {
  return FakeBackend()
    ..json(
      'GET',
      '7/',
      planDetailJson(notice: 'Some recipes are unavailable right now.'),
    )
    ..json('GET', 'form-options/', formOptionsJson(diets: ['halal']))
    ..json('GET', '', [planJson()]);
}

http.Response replacedMeal(http.Request request) {
  final id = jsonDecode(request.body)['recipe_id'] as int;
  return jsonResponse({
    'id': 11,
    'day': 1,
    'slot': 'breakfast',
    'slot_label': 'Breakfast',
    'recipe': recipeJson(id, recipeTitles[id]!, extra: {'calories': 300}),
  });
}

Finder chip(String label) => find.widgetWithText(SpoonFeedChip, label);

Finder inDialog(String label) {
  return find.descendant(of: find.byType(Dialog), matching: find.text(label));
}

class DetailLauncher extends StatelessWidget {
  const DetailLauncher({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => Navigator.of(
            context,
          ).push(PlanDetailPage.route(planId: 7, name: 'Green week')),
          child: const Text('Open plan'),
        ),
      ),
    );
  }
}

void main() {
  testWidgets('a plan shows its days, notice and actions', (tester) async {
    final backend = detailBackend();
    await backend.run(() async {
      await pumpMealPlan(tester, const PlanDetailPage(planId: 7));

      expect(find.text('Green week'), findsOneWidget);
      expect(find.text('14 Dec 2026 – 15 Dec 2026 · 2 days'), findsOneWidget);
      expect(find.text('2,000 kcal/day'), findsOneWidget);
      expect(
        find.text('Some recipes are unavailable right now.'),
        findsOneWidget,
      );
      expect(find.byType(DayCard), findsNWidgets(2));
      expect(find.text('Delete plan'), findsOneWidget);
      expect(find.text('Edit plan'), findsOneWidget);
      expect(tester.widget<SpoonFeedChip>(chip('Day 1')).selected, isTrue);

      await tester.tap(chip('Day 2'));
      await tester.pumpAndSettle();
      expect(tester.widget<SpoonFeedChip>(chip('Day 2')).selected, isTrue);
      expect(tester.widget<SpoonFeedChip>(chip('Day 1')).selected, isFalse);
    });
  });

  testWidgets('one-day and empty plans still render', (tester) async {
    final backend = FakeBackend()
      ..json(
        'GET',
        '7/',
        planDetailJson(
          name: '',
          schedule: [
            {
              'day': 1,
              'date': '2026-12-14',
              'meals': [mealJson(11, 'breakfast', recipeJson(101, 'Oats'))],
            },
          ],
        ),
      )
      ..json('GET', '8/', planDetailJson(id: 8, schedule: []));
    await backend.run(() async {
      await pumpMealPlan(tester, const PlanDetailPage(planId: 7));
      expect(find.text('Meal plan'), findsOneWidget);
      expect(find.byType(SpoonFeedChip), findsNothing);
      expect(find.byType(DayCard), findsOneWidget);

      await pumpMealPlan(
        tester,
        const PlanDetailPage(planId: 8, name: 'Green week'),
      );
      expect(find.byType(DayCard), findsNothing);
      expect(find.text('Delete plan'), findsOneWidget);
    });
  });

  testWidgets('viewing a meal opens its recipe', (tester) async {
    final backend = detailBackend()
      ..json('GET', 'recipes/101/', recipeJson(101, 'Overnight oats'));
    await backend.run(() async {
      await pumpMealPlan(tester, const PlanDetailPage(planId: 7));
      await tester.tap(find.text('View').first);
      await tester.pumpAndSettle();
      expect(find.byType(RecipeDetailPage), findsOneWidget);
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeDetailPage), findsNothing);
    });
  });

  testWidgets('replacing a meal goes through the sheet and the replaced page', (
    tester,
  ) async {
    final backend = detailBackend()
      ..reply(
        'GET',
        '7/meals/11/options/',
        (request) => jsonResponse(
          request.url.queryParameters['round'] == '1'
              ? secondRound
              : firstRound,
        ),
      )
      ..reply('POST', '7/meals/11/replace/', replacedMeal);
    await backend.run(() async {
      await pumpMealPlan(tester, const PlanDetailPage(planId: 7));

      await tester.tap(find.text('Replace').first);
      await tester.pumpAndSettle();
      expect(find.byType(ReplaceMealSheet), findsOneWidget);
      expect(find.text('Replace breakfast'), findsOneWidget);
      expect(
        find.text(
          'Day 1 · Mon, 14 Dec. Pick another recipe that fits your plan '
          '(Halal, about 450 kcal).',
        ),
        findsOneWidget,
      );
      expect(find.text('Overnight oats · 450 kcal'), findsOneWidget);
      expect(find.text('Chia pudding'), findsOneWidget);
      expect(find.text('Granola bowl'), findsOneWidget);

      await tester.tap(find.text('Show other options ↻'));
      await tester.pumpAndSettle();
      expect(backend.requests.last.url.queryParameters, {'round': '1'});
      expect(find.text('Avocado toast'), findsOneWidget);
      expect(find.text('Chia pudding'), findsNothing);

      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      expect(find.byType(MealReplacedPage), findsOneWidget);
      expect(find.text('BREAKFAST REPLACED'), findsOneWidget);
      expect(find.text('Day 1 · Monday'), findsOneWidget);
      expect(find.text('Breakfast · 20 min · 300 kcal'), findsOneWidget);
      expect(
        find.text('Lunch · Lentil soup\nDinner · Veggie curry'),
        findsOneWidget,
      );

      await tester.tap(find.text('Avocado toast'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose').at(1));
      await tester.pumpAndSettle();
      expect(find.byType(ReplaceMealSheet), findsNothing);
      expect(find.text('Granola bowl'), findsOneWidget);
      expect(jsonDecode(backend.requests.last.body), {'recipe_id': 302});

      await tester.tap(find.text('My plans'));
      await tester.pumpAndSettle();
      expect(find.byType(MyPlansPage), findsOneWidget);
      expect(find.byType(MealReplacedPage), findsNothing);
      expect(backend.sent('GET', '7/'), hasLength(2));
    });
  });

  testWidgets('the replace sheet copes with failures, no options and cancel', (
    tester,
  ) async {
    final backend = FakeBackend()
      ..json('GET', '7/', {...planDetailJson(), 'diet_labels': <String>[]})
      ..sequence('GET', '7/meals/11/options/', [
        (_) => jsonResponse({}, status: 500),
        (_) => jsonResponse({
          'current': {'id': 101, 'title': 'Overnight oats'},
          'options': [],
          'next_round': 1,
        }),
        (_) => jsonResponse(firstRound),
      ])
      ..json('POST', '7/meals/11/replace/', {}, status: 500);
    await backend.run(() async {
      await pumpMealPlan(tester, const PlanDetailPage(planId: 7));

      await tester.tap(find.text('Replace').first);
      await tester.pumpAndSettle();
      expect(find.text(ApiException.serverMessage), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(
        find.text("We couldn't find another recipe for this meal right now."),
        findsOneWidget,
      );
      expect(
        find.text(
          'Day 1 · Mon, 14 Dec. Pick another recipe that fits your plan.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(ReplaceMealSheet), findsNothing);

      await tester.tap(find.text('Replace').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose').first);
      await tester.pumpAndSettle();
      expect(find.text(ApiException.serverMessage), findsOneWidget);
      expect(find.byType(ReplaceMealSheet), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(MealReplacedPage), findsNothing);
    });
  });

  testWidgets('editing shows the warning and reloads, cancelling does not', (
    tester,
  ) async {
    final backend = detailBackend()
      ..json('PUT', '7/', {...planJson(), 'warning': 'Fewer recipes matched.'});
    await backend.run(() async {
      await pumpMealPlan(tester, const PlanDetailPage(planId: 7));

      await tester.tap(find.text('Edit plan'));
      await tester.pumpAndSettle();
      expect(find.byType(EditPlanPage), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(backend.sent('GET', '7/'), hasLength(1));

      await tester.tap(find.text('Edit plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.byType(PlanUpdatedPage), findsOneWidget);
      expect(find.text('Fewer recipes matched.'), findsOneWidget);
      expect(backend.sent('GET', '7/'), hasLength(2));

      await tester.tap(find.text('View plan'));
      await tester.pumpAndSettle();
      expect(find.byType(PlanDetailPage), findsOneWidget);
    });
  });

  testWidgets('deleting asks first, reports failures and leaves on success', (
    tester,
  ) async {
    final backend = detailBackend()
      ..sequence('DELETE', '7/', [
        (_) => jsonResponse({}, status: 500),
        (_) => http.Response('', 204),
      ]);
    await backend.run(() async {
      await pumpMealPlan(tester, const DetailLauncher());
      await tester.tap(find.text('Open plan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete plan'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this plan?'), findsOneWidget);
      await tester.tap(inDialog('Cancel'));
      await tester.pumpAndSettle();
      expect(backend.sent('DELETE', '7/'), isEmpty);

      await tester.tap(find.text('Delete plan'));
      await tester.pumpAndSettle();
      await tester.tap(inDialog('Delete plan'));
      await tester.pumpAndSettle();
      expect(find.text(ApiException.serverMessage), findsOneWidget);
      expect(find.byType(PlanDetailPage), findsOneWidget);

      await tester.tap(find.text('Delete plan'));
      await tester.pumpAndSettle();
      await tester.tap(inDialog('Delete plan'));
      await tester.pumpAndSettle();
      expect(find.byType(PlanDetailPage), findsNothing);
      expect(find.text('Open plan'), findsOneWidget);
    });
  });

  testWidgets('load errors can be retried and refresh failures are handled', (
    tester,
  ) async {
    final backend = FakeBackend()
      ..sequence('GET', '7/', [
        (_) => jsonResponse({'detail': 'Not found.'}, status: 404),
        (_) => jsonResponse(planDetailJson()),
        (_) => jsonResponse({}, status: 500),
        (_) => jsonResponse({}, status: 401),
      ]);
    await backend.run(() async {
      await pumpMealPlan(tester, const PlanDetailPage(planId: 7));
      expect(find.text(ApiException.missingMessage), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.byType(DayCard), findsNWidgets(2));

      unawaited(
        tester
            .state<RefreshIndicatorState>(find.byType(RefreshIndicator))
            .show(),
      );
      await tester.pumpAndSettle();
      expect(find.text(ApiException.serverMessage), findsOneWidget);
      expect(find.byType(DayCard), findsNWidgets(2));

      unawaited(
        tester
            .state<RefreshIndicatorState>(find.byType(RefreshIndicator))
            .show(),
      );
      await tester.pumpAndSettle();
      expect(find.text(ApiException.signedOutMessage), findsOneWidget);
      expect(find.byType(DayCard), findsNothing);
    });
  });

  testWidgets('answers that arrive after leaving are ignored', (tester) async {
    final loaded = Completer<http.Response>();
    final failed = Completer<http.Response>();
    final deleted = Completer<http.Response>();
    final backend = FakeBackend()
      ..sequence('GET', '7/', [
        (_) => loaded.future,
        (_) => failed.future,
        (_) => jsonResponse(planDetailJson()),
      ])
      ..reply('DELETE', '7/', (_) => deleted.future);
    await backend.run(() async {
      await pumpMealPlan(
        tester,
        const PlanDetailPage(planId: 7),
        settle: false,
      );
      await tester.pumpWidget(const SizedBox());
      loaded.complete(jsonResponse(planDetailJson()));
      await tester.pump();

      await pumpMealPlan(
        tester,
        const PlanDetailPage(planId: 7),
        settle: false,
      );
      await tester.pumpWidget(const SizedBox());
      failed.complete(jsonResponse({}, status: 500));
      await tester.pump();

      await pumpMealPlan(tester, const PlanDetailPage(planId: 7));
      await tester.tap(find.text('Delete plan'));
      await tester.pumpAndSettle();
      await tester.tap(inDialog('Delete plan'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      deleted.complete(jsonResponse({}, status: 500));
      await tester.pump();
      expect(find.byType(PlanDetailPage), findsNothing);
    });
  });
}
