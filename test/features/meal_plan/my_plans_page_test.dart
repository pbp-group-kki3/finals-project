import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:spoonfed_mobile/features/meal_plan/screens/create_plan_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/my_plans_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/screens/plan_detail_page.dart';
import 'package:spoonfed_mobile/features/meal_plan/services/meal_plan_api.dart';
import 'package:spoonfed_mobile/features/profiles/models/user_profile.dart';
import 'package:spoonfed_mobile/features/profiles/screens/preferences_page.dart';

import 'meal_plan_test_support.dart';

final profileJson = {
  'username': 'reyhan',
  'email': 'reyhan@example.com',
  'diet': ['halal'],
  'allergies': <String>[],
  'calorie_target': 2000,
};

void main() {
  testWidgets('plans are listed and each one opens', (tester) async {
    final backend = FakeBackend()
      ..json('GET', '', [
        planJson(),
        planJson(id: 8, name: 'Lean week', days: 1, dietLabels: const []),
      ])
      ..json('GET', '7/', planDetailJson())
      ..json('GET', 'form-options/', formOptionsJson());
    await backend.run(() async {
      await pumpMealPlan(tester, const MyPlansPage());

      expect(find.text('My plans'), findsOneWidget);
      expect(find.text('14 Dec 2026 – 15 Dec 2026 · 2 days'), findsOneWidget);
      expect(find.text('14 Dec 2026 · 1 day'), findsOneWidget);
      expect(find.text('No preference'), findsOneWidget);
      expect(find.text('+ Create meal plan'), findsOneWidget);

      await tester.tap(find.text('Green week'));
      await tester.pumpAndSettle();
      expect(find.byType(PlanDetailPage), findsOneWidget);
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(backend.sent('GET', ''), hasLength(2));

      await tester.tap(find.text('+ Create meal plan'));
      await tester.pumpAndSettle();
      expect(find.byType(CreatePlanPage), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(backend.sent('GET', ''), hasLength(3));
    });
  });

  testWidgets('an empty list shows the profile the plans will use', (
    tester,
  ) async {
    final backend = FakeBackend()
      ..json('GET', '', [])
      ..json(
        'GET',
        'form-options/',
        formOptionsJson(
          diets: ['halal', 'vegan'],
          allergies: ['peanut', 'soy'],
        ),
      );
    await backend.run(() async {
      await pumpMealPlan(tester, const MyPlansPage());

      expect(find.text('Plans use your profile'), findsOneWidget);
      expect(find.text('Vegan'), findsOneWidget);
      expect(find.text('Halal'), findsOneWidget);
      expect(find.text('Peanuts, Soy'), findsOneWidget);
      expect(find.text('No meal plans yet'), findsOneWidget);
      expect(
        find.text('Create a plan to organize your meals.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Create meal plan'));
      await tester.pumpAndSettle();
      expect(find.byType(CreatePlanPage), findsOneWidget);
    });
  });

  testWidgets('the profile strip copes without form options', (tester) async {
    final backend = FakeBackend()
      ..json('GET', '', [])
      ..json('GET', 'form-options/', {}, status: 500);
    await backend.run(() async {
      await pumpMealPlan(tester, const MyPlansPage());
      expect(find.text('No allergies set'), findsOneWidget);
      expect(find.text('Edit preferences →'), findsOneWidget);
    });
  });

  testWidgets(
    'Edit preferences opens the profile editor and reloads after a save',
    (tester) async {
      final request = FakeRequest(onGet: (url) async => profileJson);
      final backend = FakeBackend()
        ..json('GET', '', [])
        ..json('GET', 'form-options/', formOptionsJson(diets: ['halal']));
      await backend.run(() async {
        await pumpMealPlan(tester, const MyPlansPage(), request: request);

        await tester.tap(find.text('Edit preferences →'));
        await tester.pumpAndSettle();
        expect(find.byType(PreferencesPage), findsOneWidget);
        expect(request.gets.single, endsWith('/api/auth/profile/'));
        Navigator.of(tester.element(find.byType(PreferencesPage))).pop();
        await tester.pumpAndSettle();
        expect(backend.sent('GET', ''), hasLength(1));

        await tester.tap(find.text('Edit preferences →'));
        await tester.pumpAndSettle();
        Navigator.of(
          tester.element(find.byType(PreferencesPage)),
        ).pop(UserProfile.fromJson(profileJson));
        await tester.pumpAndSettle();
        expect(find.byType(PreferencesPage), findsNothing);
        expect(backend.sent('GET', ''), hasLength(2));
      });
    },
  );

  testWidgets('Edit preferences explains why the profile could not load', (
    tester,
  ) async {
    final request = FakeRequest(
      onGet: (url) async => {'message': 'Session expired.'},
    );
    final backend = FakeBackend()
      ..json('GET', '', [])
      ..json('GET', 'form-options/', formOptionsJson());
    await backend.run(() async {
      await pumpMealPlan(tester, const MyPlansPage(), request: request);

      await tester.tap(find.text('Edit preferences →'));
      await tester.pumpAndSettle();
      expect(find.text('Session expired.'), findsOneWidget);
      expect(find.byType(PreferencesPage), findsNothing);

      request.onGet = (url) async => throw Exception('offline');
      await tester.tap(find.text('Edit preferences →'));
      await tester.pumpAndSettle();
      expect(find.text('Unable to load your profile.'), findsOneWidget);
    });
  });

  testWidgets('load errors can be retried', (tester) async {
    final backend = FakeBackend()
      ..sequence('GET', '', [
        (_) => jsonResponse({}, status: 500),
        (_) => jsonResponse([planJson()]),
      ]);
    await backend.run(() async {
      await pumpMealPlan(tester, const MyPlansPage());
      expect(find.text(ApiException.serverMessage), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Green week'), findsOneWidget);
    });
  });

  testWidgets(
    'open reuses My plans and Browse recipes goes back to the start',
    (tester) async {
      final backend = FakeBackend()..json('GET', '', [planJson()]);
      await backend.run(() async {
        await pumpMealPlan(
          tester,
          Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => MyPlansPage.open(context),
                  child: const Text('Start'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Start'));
        await tester.pumpAndSettle();
        expect(find.byType(MyPlansPage), findsOneWidget);
        MyPlansPage.open(tester.element(find.byType(MyPlansPage)));
        await tester.pumpAndSettle();
        expect(find.byType(MyPlansPage), findsOneWidget);
        expect(backend.sent('GET', ''), hasLength(1));

        await tester.tap(find.text('Browse recipes'));
        await tester.pumpAndSettle();
        expect(find.byType(MyPlansPage), findsNothing);
        expect(find.text('Start'), findsOneWidget);
      });
    },
  );

  testWidgets('answers that arrive after leaving are ignored', (tester) async {
    final plans = Completer<http.Response>();
    final failing = Completer<http.Response>();
    final profile = Completer<dynamic>();
    final backend = FakeBackend()
      ..sequence('GET', '', [
        (_) => jsonResponse([]),
        (_) => plans.future,
        (_) => failing.future,
      ])
      ..json('GET', 'form-options/', formOptionsJson());
    final request = FakeRequest(onGet: (url) => profile.future);
    await backend.run(() async {
      await pumpMealPlan(tester, const MyPlansPage(), request: request);
      await tester.tap(find.text('Edit preferences →'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      profile.complete(profileJson);
      await tester.pump();

      await pumpMealPlan(
        tester,
        const MyPlansPage(),
        request: request,
        settle: false,
      );
      await tester.pumpWidget(const SizedBox());
      plans.complete(jsonResponse([planJson()]));
      await tester.pump();

      await pumpMealPlan(
        tester,
        const MyPlansPage(),
        request: request,
        settle: false,
      );
      await tester.pumpWidget(const SizedBox());
      failing.complete(jsonResponse({}, status: 500));
      await tester.pump();
      expect(find.byType(MyPlansPage), findsNothing);
    });
  });

  testWidgets('a profile error after leaving is ignored', (tester) async {
    final profile = Completer<dynamic>();
    final backend = FakeBackend()
      ..json('GET', '', [])
      ..json('GET', 'form-options/', formOptionsJson());
    final request = FakeRequest(onGet: (url) => profile.future);
    await backend.run(() async {
      await pumpMealPlan(tester, const MyPlansPage(), request: request);
      await tester.tap(find.text('Edit preferences →'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      profile.complete({'message': 'Session expired.'});
      await tester.pump();
      expect(find.text('Session expired.'), findsNothing);
    });
  });
}
