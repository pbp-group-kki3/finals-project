import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:spoonfed_mobile/core/widgets/mobile_actions.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_chips.dart';
import 'package:spoonfed_mobile/features/meal_plan/models/meal_plan.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/edit_plan_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/plan_updated_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/services/meal_plan_api.dart';

import 'meal_plan_test_support.dart';

class EditLauncher extends StatelessWidget {
  const EditLauncher({super.key, required this.plan, required this.results});

  final MealPlanSummary plan;
  final List<PlanSaveResult?> results;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () async => results.add(
            await Navigator.of(context).push(EditPlanPage.route(plan: plan)),
          ),
          child: const Text('Open editor'),
        ),
      ),
    );
  }
}

Finder action(String label) => find.widgetWithText(MobileAction, label);

String fieldText(WidgetTester tester, int index) {
  return tester
      .widget<TextField>(find.byType(TextField).at(index))
      .controller!
      .text;
}

FakeBackend editBackend() {
  return FakeBackend()..json('GET', 'form-options/', formOptionsJson());
}

void main() {
  final plan = MealPlanSummary.fromJson(planJson());

  testWidgets('the form is prefilled and saved changes reach the caller', (
    tester,
  ) async {
    final results = <PlanSaveResult?>[];
    final backend = editBackend()
      ..json('PUT', '7/', {
        ...planJson(name: 'Lean week'),
        'warning': 'Fewer recipes matched.',
      });
    await backend.run(() async {
      await pumpMealPlan(tester, EditLauncher(plan: plan, results: results));
      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Green week'), findsOneWidget);
      expect(fieldText(tester, 0), 'Green week');
      expect(find.text('14 December 2026'), findsOneWidget);
      expect(fieldText(tester, 1), '2');
      expect(find.text('Halal'), findsOneWidget);
      expect(find.text('Peanuts'), findsOneWidget);
      expect(find.text('No'), findsOneWidget);
      expect(fieldText(tester, 2), '2000');

      await tester.enterText(find.byType(TextField).at(0), 'Lean week');

      await tester.tap(find.text('Peanuts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gluten free'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gluten free, Peanuts'));
      await tester.pumpAndSettle();
      expect(find.text('Dairy free'), findsNothing);

      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(find.text('Yes'), findsOneWidget);

      await tester.tap(find.text('14 December 2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('20 December 2026'), findsOneWidget);

      await tester.tap(find.text('Halal'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(SpoonFeedChip, 'Vegan'));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Vegan, Halal'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(2), '1800');
      await tester.tap(action('Save changes'));
      await tester.pumpAndSettle();

      expect(jsonDecode(backend.sent('PUT', '7/').single.body), {
        'name': 'Lean week',
        'start_date': '2026-12-20',
        'days': 2,
        'diet': ['vegan', 'halal'],
        'allergies': ['gluten', 'peanut'],
        'include_snack': true,
        'calorie_goal': 1800,
      });
      expect(find.byType(PlanUpdatedPage), findsOneWidget);
      expect(find.text('Lean week updated'), findsOneWidget);
      expect(find.text('Your meal plan was updated.'), findsOneWidget);
      expect(results.single?.warning, 'Fewer recipes matched.');

      await tester.tap(find.text('View plan'));
      await tester.pumpAndSettle();
      expect(find.text('Open editor'), findsOneWidget);
    });
  });

  testWidgets('validation and server errors are shown and cleared', (
    tester,
  ) async {
    final backend = editBackend()
      ..sequence('PUT', '7/', [
        (_) => jsonResponse({
          'allergies': ['Too many allergies.'],
          'start_date': ['Start date cannot be in the past.'],
          'diet': ['Unknown diet.'],
          'reason': ['This plan is locked.'],
        }, status: 400),
        (_) => jsonResponse({}, status: 500),
      ]);
    await backend.run(() async {
      await pumpMealPlan(
        tester,
        EditPlanPage(plan: MealPlanSummary.fromJson(planJson(calorieGoal: 0))),
      );
      expect(fieldText(tester, 2), '');

      await tester.enterText(find.byType(TextField).at(0), ' ');
      await tester.enterText(find.byType(TextField).at(1), '0');
      await tester.enterText(find.byType(TextField).at(2), '99');
      await tester.tap(action('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Give your plan a name.'), findsOneWidget);
      expect(find.text('Enter a number between 1 and 14.'), findsOneWidget);
      expect(
        find.text('Enter a goal between 1,000 and 5,000 kcal.'),
        findsOneWidget,
      );
      expect(find.text(ApiException.checkFieldsMessage), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), 'Green week');
      await tester.enterText(find.byType(TextField).at(1), '3');
      await tester.enterText(find.byType(TextField).at(2), '2000');
      await tester.pump();
      expect(find.text('Give your plan a name.'), findsNothing);
      expect(find.text('Enter a number between 1 and 14.'), findsNothing);
      expect(
        find.text('Enter a goal between 1,000 and 5,000 kcal.'),
        findsNothing,
      );

      await tester.tap(action('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Too many allergies.'), findsOneWidget);
      expect(find.text('Start date cannot be in the past.'), findsOneWidget);
      expect(find.text('Unknown diet.'), findsOneWidget);
      expect(find.text('This plan is locked.'), findsNWidgets(2));

      await tester.tap(find.text('Peanuts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eggs'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Peanuts, Eggs'));
      await tester.pumpAndSettle();
      expect(find.text('Too many allergies.'), findsNothing);

      await tester.tap(find.text('14 December 2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Start date cannot be in the past.'), findsNothing);

      await tester.tap(find.text('Halal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Unknown diet.'), findsNothing);

      await tester.tap(action('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text(ApiException.serverMessage), findsNWidgets(2));
    });
  });

  testWidgets('options that fail to load can be retried and Cancel leaves', (
    tester,
  ) async {
    final results = <PlanSaveResult?>[];
    final backend = FakeBackend()
      ..sequence('GET', 'form-options/', [
        (_) => jsonResponse({}, status: 500),
        (_) => jsonResponse(formOptionsJson()),
      ]);
    await backend.run(() async {
      await pumpMealPlan(tester, EditLauncher(plan: plan, results: results));
      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();
      expect(find.text(ApiException.serverMessage), findsOneWidget);
      expect(
        tester.widget<MobileAction>(action('Save changes')).onPressed,
        isNull,
      );

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('14 December 2026'), findsOneWidget);

      await tester.tap(action('Cancel'));
      await tester.pumpAndSettle();
      expect(results, [null]);
    });
  });

  testWidgets('answers that arrive after leaving are ignored', (tester) async {
    final options = Completer<http.Response>();
    final failedOptions = Completer<http.Response>();
    final saved = Completer<http.Response>();
    final rejected = Completer<http.Response>();
    final backend = FakeBackend()
      ..sequence('GET', 'form-options/', [
        (_) => options.future,
        (_) => failedOptions.future,
        (_) => jsonResponse(formOptionsJson()),
      ])
      ..sequence('PUT', '7/', [(_) => saved.future, (_) => rejected.future]);
    await backend.run(() async {
      await pumpMealPlan(tester, EditPlanPage(plan: plan), settle: false);
      await tester.pumpWidget(const SizedBox());
      options.complete(jsonResponse(formOptionsJson()));
      await tester.pump();

      await pumpMealPlan(tester, EditPlanPage(plan: plan), settle: false);
      await tester.pumpWidget(const SizedBox());
      failedOptions.complete(jsonResponse({}, status: 500));
      await tester.pump();

      for (final pending in [saved, rejected]) {
        await pumpMealPlan(tester, EditPlanPage(plan: plan));
        await tester.tap(action('Save changes'));
        await tester.pump();
        expect(find.text('Saving changes…'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        pending.complete(
          pending == saved
              ? jsonResponse(planJson())
              : jsonResponse({}, status: 500),
        );
        await tester.pump();
      }
      expect(find.byType(PlanUpdatedPage), findsNothing);
    });
  });
}
