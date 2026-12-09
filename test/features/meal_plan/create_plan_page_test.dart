import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:spoonfed_mobile/core/widgets/mobile_actions.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_chips.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/create_plan_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/diet_picker_sheet.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/plan_detail_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/services/meal_plan_api.dart';
import 'package:spoonfed_mobile/features/meal_plan/utils/plan_validation.dart';

import 'meal_plan_test_support.dart';

FakeBackend createBackend() {
  return FakeBackend()..json(
    'GET',
    'form-options/',
    formOptionsJson(
      diets: ['halal'],
      allergies: ['sesame'],
      includeSnack: true,
    ),
  );
}

Finder chip(String label) => find.widgetWithText(SpoonFeedChip, label);

Finder action(String label) => find.widgetWithText(MobileAction, label);

String fieldText(WidgetTester tester, int index) {
  return tester
      .widget<TextField>(find.byType(TextField).at(index))
      .controller!
      .text;
}

Future<void> pickDiets(
  WidgetTester tester,
  String current,
  List<String> taps,
) async {
  await tester.tap(find.text('$current  ▾'));
  await tester.pumpAndSettle();
  expect(find.byType(DietPickerSheet), findsOneWidget);
  for (final label in taps) {
    await tester.tap(chip(label));
    await tester.pump();
  }
  await tester.tap(find.text('Done'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the form starts from the profile defaults', (tester) async {
    final backend = createBackend();
    await backend.run(() async {
      await pumpMealPlan(tester, const CreatePlanPage());

      expect(find.text('Create a meal plan'), findsOneWidget);
      expect(find.text('14/12/2026'), findsOneWidget);
      expect(fieldText(tester, 1), '7');
      expect(find.text('Between 1 and 14 days.'), findsOneWidget);
      expect(find.text('Halal  ▾'), findsOneWidget);
      expect(tester.widget<SpoonFeedChip>(chip('Sesame')).selected, isTrue);
      expect(tester.widget<SpoonFeedChip>(chip('Peanuts')).selected, isFalse);
      expect(find.text('✓ Include a snack every day'), findsOneWidget);
      expect(find.text('e.g. 2000'), findsOneWidget);
    });
  });

  testWidgets('validation errors show up and clear as fields change', (
    tester,
  ) async {
    final backend = createBackend();
    await backend.run(() async {
      await pumpMealPlan(tester, const CreatePlanPage());

      await tester.tap(action('Create plan'));
      await tester.pumpAndSettle();
      expect(find.text('Give your plan a name.'), findsOneWidget);
      expect(find.text(ApiException.checkFieldsMessage), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), 'Green week');
      await tester.pump();
      expect(find.text('Give your plan a name.'), findsNothing);

      await tester.enterText(find.byType(TextField).at(1), '30');
      await tester.enterText(find.byType(TextField).at(2), '900');
      await tester.tap(action('Create plan'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a number between 1 and 14.'), findsOneWidget);
      expect(
        find.text('Enter a goal between 1,000 and 5,000 kcal.'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField).at(1), '5');
      await tester.enterText(find.byType(TextField).at(2), '1800');
      await tester.pump();
      expect(find.text('Enter a number between 1 and 14.'), findsNothing);
      expect(
        find.text('Enter a goal between 1,000 and 5,000 kcal.'),
        findsNothing,
      );

      await pickDiets(tester, 'Halal', ['Ketogenic', 'Vegan', 'Halal']);
      expect(find.text('Vegan, Ketogenic  ▾'), findsOneWidget);
      await tester.tap(action('Create plan'));
      await tester.pumpAndSettle();
      expect(find.text(dietConflictMessage), findsOneWidget);

      await pickDiets(tester, 'Vegan, Ketogenic', ['Ketogenic']);
      expect(find.text(dietConflictMessage), findsNothing);
      expect(find.text('Vegan  ▾'), findsOneWidget);
      expect(backend.sent('POST', ''), isEmpty);
    });
  });

  testWidgets('dates, allergies and the snack option can be changed', (
    tester,
  ) async {
    final backend = createBackend();
    await backend.run(() async {
      await pumpMealPlan(tester, const CreatePlanPage());

      await tester.tap(find.text('14/12/2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('20/12/2026'), findsOneWidget);

      await tester.tap(find.text('20/12/2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(find.text('20/12/2026'), findsOneWidget);

      await tester.tap(chip('Peanuts'));
      await tester.pump();
      expect(tester.widget<SpoonFeedChip>(chip('Peanuts')).selected, isTrue);
      await tester.tap(chip('Peanuts'));
      await tester.pump();
      expect(tester.widget<SpoonFeedChip>(chip('Peanuts')).selected, isFalse);
      await tester.tap(chip('Sesame'));
      await tester.pump();
      expect(chip('Sesame'), findsNothing);

      await tester.tap(find.text('✓ Include a snack every day'));
      await tester.pump();
      expect(find.text('Include a snack every day'), findsOneWidget);

      await tester.tap(find.text('Halal  ▾'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.byType(DietPickerSheet), findsNothing);
      expect(find.text('Halal  ▾'), findsOneWidget);
    });
  });

  testWidgets('a valid plan is created and opens its detail page', (
    tester,
  ) async {
    final created = Completer<http.Response>();
    final backend = createBackend()
      ..reply('POST', '', (_) => created.future)
      ..json('GET', '7/', planDetailJson());
    await backend.run(() async {
      await pumpMealPlan(tester, const CreatePlanPage());

      await tester.enterText(find.byType(TextField).at(0), '  Green week ');
      await tester.tap(action('Create plan'));
      await tester.pump();
      expect(find.text('Creating plan…'), findsOneWidget);
      expect(tester.widget<MobileAction>(action('Cancel')).onPressed, isNull);

      created.complete(
        jsonResponse({
          ...planJson(),
          'warning': 'Only 5 recipes matched your filters.',
        }),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PlanDetailPage), findsOneWidget);
      expect(find.byType(CreatePlanPage), findsNothing);
      expect(find.text('Only 5 recipes matched your filters.'), findsOneWidget);
      expect(jsonDecode(backend.sent('POST', '').single.body), {
        'name': 'Green week',
        'start_date': '2026-12-14',
        'days': 7,
        'diet': ['halal'],
        'allergies': ['sesame'],
        'include_snack': true,
        'calorie_goal': null,
      });
    });
  });

  testWidgets('server errors land next to their fields', (tester) async {
    final backend = createBackend()
      ..sequence('POST', '', [
        (_) => jsonResponse({
          'name': ['You already have a plan with this name.'],
          'allergies': ['Pick fewer allergies.'],
          'start_date': ['Start date cannot be in the past.'],
          'plan_limit': ['You can only keep 10 plans.'],
        }, status: 400),
        (_) => jsonResponse({
          'days': ['Too many days.'],
        }, status: 400),
        (_) => jsonResponse({}, status: 500),
      ]);
    await backend.run(() async {
      await pumpMealPlan(tester, const CreatePlanPage());
      await tester.enterText(find.byType(TextField).at(0), 'Green week');

      await tester.tap(action('Create plan'));
      await tester.pumpAndSettle();
      expect(
        find.text('You already have a plan with this name.'),
        findsOneWidget,
      );
      expect(find.text('Pick fewer allergies.'), findsOneWidget);
      expect(find.text('Start date cannot be in the past.'), findsOneWidget);
      expect(find.text('You can only keep 10 plans.'), findsNWidgets(2));

      await tester.tap(chip('Peanuts'));
      await tester.enterText(find.byType(TextField).at(0), 'Green week 2');
      await tester.tap(find.text('14/12/2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Pick fewer allergies.'), findsNothing);
      expect(
        find.text('You already have a plan with this name.'),
        findsNothing,
      );
      expect(find.text('Start date cannot be in the past.'), findsNothing);

      await tester.tap(action('Create plan'));
      await tester.pumpAndSettle();
      expect(find.text('Too many days.'), findsOneWidget);
      expect(find.text(ApiException.checkFieldsMessage), findsOneWidget);

      await tester.tap(action('Create plan'));
      await tester.pumpAndSettle();
      expect(find.text(ApiException.serverMessage), findsNWidgets(2));
    });
  });

  testWidgets('options that fail to load can be retried', (tester) async {
    final backend = FakeBackend()
      ..sequence('GET', 'form-options/', [
        (_) => jsonResponse({}, status: 500),
        (_) => jsonResponse(formOptionsJson()),
      ]);
    await backend.run(() async {
      await pumpMealPlan(tester, const CreatePlanPage());
      expect(find.text(ApiException.serverMessage), findsOneWidget);
      expect(
        tester.widget<MobileAction>(action('Create plan')).onPressed,
        isNull,
      );

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('No preference  ▾'), findsOneWidget);
    });
  });

  testWidgets('answers that arrive after leaving are ignored', (tester) async {
    final options = Completer<http.Response>();
    final failedOptions = Completer<http.Response>();
    final created = Completer<http.Response>();
    final rejected = Completer<http.Response>();
    final backend = FakeBackend()
      ..sequence('GET', 'form-options/', [
        (_) => options.future,
        (_) => failedOptions.future,
        (_) => jsonResponse(formOptionsJson()),
      ])
      ..sequence('POST', '', [(_) => created.future, (_) => rejected.future]);
    await backend.run(() async {
      await pumpMealPlan(tester, const CreatePlanPage(), settle: false);
      await tester.pumpWidget(const SizedBox());
      options.complete(jsonResponse(formOptionsJson()));
      await tester.pump();

      await pumpMealPlan(tester, const CreatePlanPage(), settle: false);
      await tester.pumpWidget(const SizedBox());
      failedOptions.complete(jsonResponse({}, status: 500));
      await tester.pump();

      for (final pending in [created, rejected]) {
        await pumpMealPlan(tester, const CreatePlanPage());
        await tester.enterText(find.byType(TextField).at(0), 'Green week');
        await tester.tap(action('Create plan'));
        await tester.pump();
        await tester.pumpWidget(const SizedBox());
        pending.complete(
          pending == created
              ? jsonResponse(planJson())
              : jsonResponse({}, status: 500),
        );
        await tester.pump();
      }
      expect(find.byType(PlanDetailPage), findsNothing);
    });
  });
}
