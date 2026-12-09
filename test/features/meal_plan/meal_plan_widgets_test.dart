import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonfed_mobile/core/theme/app_colors.dart';
import 'package:spoonfed_mobile/core/theme/app_theme.dart';
import 'package:spoonfed_mobile/features/meal_plan/models/meal_plan.dart';
import 'package:spoonfed_mobile/features/meal_plan/models/plan_form_options.dart';
import 'package:spoonfed_mobile/features/meal_plan/models/recipe.dart';
import 'package:spoonfed_mobile/features/meal_plan/services/meal_plan_api.dart';
import 'package:spoonfed_mobile/features/meal_plan/widgets/buttons.dart';
import 'package:spoonfed_mobile/features/meal_plan/widgets/cards.dart';
import 'package:spoonfed_mobile/features/meal_plan/widgets/fields.dart';
import 'package:spoonfed_mobile/features/meal_plan/widgets/meal_plan_style.dart';
import 'package:spoonfed_mobile/features/meal_plan/widgets/sheets.dart';
import 'package:spoonfed_mobile/features/meal_plan/widgets/status_views.dart';

import 'meal_plan_test_support.dart';

Future<void> pumpBody(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(2400, 7200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.mobile,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  final plan = MealPlanSummary.fromJson(planJson());
  final recipe = RecipeSummary.fromJson(recipeJson(101, 'Overnight oats'));

  group('Buttons', () {
    testWidgets('MealPlanButton covers tones, busy and disabled states', (
      tester,
    ) async {
      var taps = 0;
      await pumpBody(
        tester,
        Column(
          children: [
            MealPlanButton(label: 'Primary', onPressed: () => taps++),
            MealPlanButton(
              label: 'Secondary',
              tone: MealPlanButtonTone.secondary,
              onPressed: () {},
            ),
            MealPlanButton(
              label: 'Ghost',
              tone: MealPlanButtonTone.ghost,
              height: 36,
              expand: false,
              onPressed: () {},
            ),
            MealPlanButton(label: 'Busy', busy: true, onPressed: () => taps++),
            const MealPlanButton(label: 'Disabled', onPressed: null),
          ],
        ),
      );

      await tester.tap(find.text('Primary'));
      await tester.tap(find.textContaining('Busy'), warnIfMissed: false);
      expect(taps, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('Disabled'),
          matching: find.byWidgetPredicate(
            (widget) => widget is Opacity && widget.opacity == 0.5,
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('ButtonPair and LinkText lay out and react to taps', (
      tester,
    ) async {
      var opened = false;
      await pumpBody(
        tester,
        Column(
          children: [
            const ButtonPair(first: Text('Left'), second: Text('Right')),
            LinkText('Edit preferences →', onTap: () => opened = true),
            const LinkText('Plain text'),
          ],
        ),
      );

      expect(find.text('Left'), findsOneWidget);
      expect(find.text('Right'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('Plain text'),
          matching: find.byType(InkWell),
        ),
        findsNothing,
      );
      await tester.tap(find.text('Edit preferences →'));
      expect(opened, isTrue);
    });
  });

  group('Fields', () {
    testWidgets('text and tap fields show labels, helpers and errors', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final changes = <String>[];
      var tapped = 0;
      await pumpBody(
        tester,
        Column(
          children: [
            const FieldLabel('Small label', small: true),
            MealPlanTextField(
              label: 'Number of days',
              controller: controller,
              number: true,
              helper: 'Between 1 and 14 days.',
              error: 'Enter a number between 1 and 14.',
              onChanged: changes.add,
            ),
            TapField(
              label: 'Diet',
              value: 'No preference',
              caret: true,
              placeholder: true,
              error: 'Pick fewer diets.',
              onTap: () => tapped++,
            ),
            const TapField(
              label: 'Start date',
              value: '14/12/2026',
              muted: true,
              smallLabel: true,
              onTap: null,
            ),
          ],
        ),
      );

      expect(find.text('Small label'), findsOneWidget);
      expect(find.text('Between 1 and 14 days.'), findsOneWidget);
      expect(find.text('Enter a number between 1 and 14.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'a12');
      expect(controller.text, '12');
      expect(changes.last, '12');

      expect(find.text('Pick fewer diets.'), findsOneWidget);
      await tester.tap(find.text('No preference  ▾'));
      expect(tapped, 1);
      await tester.tap(find.text('14/12/2026'));
      expect(tapped, 1);
    });

    testWidgets('ChoiceMenuField opens, closes and reports a choice', (
      tester,
    ) async {
      final picked = <String>[];
      await pumpBody(
        tester,
        Column(
          children: [
            ChoiceMenuField(
              label: 'Meal',
              choices: PlanFormOptions.fallbackMealTypes,
              selected: '',
              onSelected: picked.add,
            ),
            ChoiceMenuField(
              label: 'Include a snack',
              choices: const [Choice('yes', 'Yes'), Choice('no', 'No')],
              selected: 'no',
              enabled: false,
              caret: false,
              onSelected: picked.add,
            ),
          ],
        ),
      );

      await tester.tap(find.text('Any meal  ▾'));
      await tester.pumpAndSettle();
      expect(find.text('Breakfast'), findsOneWidget);
      await tester.tap(find.text('Any meal  ▾'));
      await tester.pumpAndSettle();
      expect(find.text('Breakfast'), findsNothing);

      await tester.tap(find.text('Any meal  ▾'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Breakfast'));
      await tester.pumpAndSettle();
      expect(picked, ['breakfast']);

      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();
      expect(find.text('Yes'), findsNothing);
    });

    testWidgets('MultiChoiceMenuField keeps choices in menu order', (
      tester,
    ) async {
      var selected = <String>['peanut'];
      await pumpBody(
        tester,
        StatefulBuilder(
          builder: (context, setState) => MultiChoiceMenuField(
            label: 'Allergies and intolerances',
            choices: PlanFormOptions.fallbackAllergies,
            selected: selected,
            error: 'Too many allergies.',
            onChanged: (value) => setState(() => selected = value),
          ),
        ),
      );

      expect(find.text('Peanuts  ▾'), findsOneWidget);
      expect(find.text('Too many allergies.'), findsOneWidget);
      await tester.tap(find.text('Peanuts  ▾'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gluten free'));
      await tester.pumpAndSettle();
      expect(selected, ['gluten', 'peanut']);
      await tester.tap(find.text('Peanuts'));
      await tester.pumpAndSettle();
      expect(selected, ['gluten']);
      await tester.tap(find.text('Gluten free'));
      await tester.pumpAndSettle();
      expect(selected, isEmpty);
      expect(find.text('None  ▾'), findsOneWidget);
    });

    testWidgets('RecipeSearchField submits from the keyboard and the button', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var submits = 0;
      await pumpBody(
        tester,
        RecipeSearchField(controller: controller, onSubmit: () => submits++),
      );

      expect(find.text('e.g. oats'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'oats');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.tap(find.byTooltip('Search'));
      expect(submits, 2);
      expect(controller.text, 'oats');
    });

    testWidgets('MealPlanCheckbox toggles its value', (tester) async {
      var value = false;
      await pumpBody(
        tester,
        StatefulBuilder(
          builder: (context, setState) => MealPlanCheckbox(
            label: 'Gluten free',
            value: value,
            onChanged: (next) => setState(() => value = next),
          ),
        ),
      );

      await tester.tap(find.text('Gluten free'));
      await tester.pump();
      expect(value, isTrue);
      expect(find.text('✓ Gluten free'), findsOneWidget);
    });

    testWidgets('showPlanDatePicker clamps its start and returns the pick', (
      tester,
    ) async {
      final results = <DateTime?>[];
      var initial = DateTime(1990);
      await pumpBody(
        tester,
        Builder(
          builder: (context) => MealPlanButton(
            label: 'Pick',
            onPressed: () async {
              results.add(
                await showPlanDatePicker(
                  context: context,
                  initialDate: initial,
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();
      expect(find.text('Start date'), findsOneWidget);
      expect(find.text('January 2000'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      initial = DateTime(2200);
      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();
      expect(find.text('December 2100'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      initial = DateTime(2026, 12, 14);
      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(results, [null, null, DateTime(2026, 12, 20)]);
    });
  });

  group('Status views and sheets', () {
    testWidgets('loading, error, note and footer render', (tester) async {
      var retries = 0;
      await pumpBody(
        tester,
        Column(
          children: [
            const MealPlanLoading(),
            MealPlanError(
              error: const ApiException('Something broke.'),
              onRetry: () => retries++,
            ),
            const DataNote(),
            const MealPlanFooter(),
          ],
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Something broke.'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retries, 1);
      expect(find.text(dataNoteText), findsOneWidget);
      expect(find.text(footerText), findsOneWidget);
    });

    testWidgets('showMealPlanMessage replaces the current snack bar', (
      tester,
    ) async {
      await pumpBody(
        tester,
        Builder(
          builder: (context) => Column(
            children: [
              MealPlanButton(
                label: 'Info',
                onPressed: () => showMealPlanMessage(context, 'Saved.'),
              ),
              MealPlanButton(
                label: 'Error',
                onPressed: () =>
                    showMealPlanMessage(context, 'Failed.', error: true),
              ),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Info'));
      await tester.pump();
      expect(find.text('Saved.'), findsOneWidget);
      await tester.tap(find.text('Error'));
      await tester.pumpAndSettle();
      expect(find.text('Saved.'), findsNothing);
      expect(
        tester.widget<SnackBar>(find.byType(SnackBar)).backgroundColor,
        AppColors.danger,
      );
    });

    testWidgets('showMealPlanSheet frames its content', (tester) async {
      await pumpBody(
        tester,
        Builder(
          builder: (context) => MealPlanButton(
            label: 'Open',
            onPressed: () => showMealPlanSheet<void>(
              context: context,
              builder: (_) => const SheetFrame(children: [Text('Sheet body')]),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Sheet body'), findsOneWidget);
      expect(find.byType(SheetFrame), findsOneWidget);
    });

    testWidgets('confirmDeletePlan answers for each choice', (tester) async {
      final answers = <bool>[];
      await pumpBody(
        tester,
        Builder(
          builder: (context) => MealPlanButton(
            label: 'Delete',
            onPressed: () async =>
                answers.add(await confirmDeletePlan(context, plan)),
          ),
        ),
      );

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this plan?'), findsOneWidget);
      expect(
        find.textContaining('“Green week” and its 2 days of meals'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete plan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(answers, [false, true, false]);
    });
  });

  group('Cards', () {
    testWidgets('badges, photo wells and recipe cards', (tester) async {
      var opened = 0;
      await pumpBody(
        tester,
        Column(
          children: [
            const MealPlanBadge('Halal', success: true),
            ...planTagBadges(plan),
            ...planTagBadges(
              MealPlanSummary.fromJson(planJson(dietLabels: const [])),
            ),
            const PhotoWell(imageUrl: '', height: 40, showLabel: true),
            const PhotoWell(
              imageUrl: 'https://img.spoonacular.com/oats.jpg',
              height: 40,
              width: 40,
            ),
            RecipeCard(recipe: recipe, onTap: () => opened++),
            const RecipeCard(recipe: RecipeSummary(id: 0, title: 'Bare')),
          ],
        ),
      );
      await tester.pump();

      expect(find.text('Halal'), findsNWidgets(3));
      expect(find.text('No preference'), findsOneWidget);
      expect(find.text('2,000 kcal/day'), findsNWidgets(2));
      expect(find.text('No photo'), findsNWidgets(3));
      expect(find.text('20 min · 2 servings'), findsOneWidget);
      expect(find.text('450 kcal · P 21 g'), findsOneWidget);
      await tester.tap(find.text('Overnight oats'));
      await tester.tap(find.text('Bare'));
      expect(opened, 1);
    });

    testWidgets('link, plan and new plan cards', (tester) async {
      final taps = <String>[];
      await pumpBody(
        tester,
        Column(
          children: [
            LinkCard(
              title: 'Meal of the Day',
              subtitle: 'Featured recipe and community',
              onTap: () => taps.add('link'),
            ),
            PlanCard(plan: plan, onTap: () => taps.add('plan')),
            NewPlanTile(onTap: () => taps.add('new')),
          ],
        ),
      );

      expect(find.text('Featured recipe and community'), findsOneWidget);
      expect(find.text('14 Dec 2026 – 15 Dec 2026 · 2 days'), findsOneWidget);
      expect(find.text('Open plan →'), findsOneWidget);
      expect(
        find.text('Pick a diet, number of days and a calorie goal.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Meal of the Day'));
      await tester.tap(find.text('Green week'));
      await tester.tap(find.text('+ Create meal plan'));
      expect(taps, ['link', 'plan', 'new']);
    });

    testWidgets('day cards list meals with replace and view actions', (
      tester,
    ) async {
      final detail = MealPlanDetail.fromJson(planDetailJson());
      final replaced = <String>[];
      final viewed = <String>[];
      await pumpBody(
        tester,
        Column(
          children: [
            DayCard(
              day: detail.schedule.first,
              onReplace: (meal) => replaced.add(meal.recipe.title),
              onView: (meal) => viewed.add(meal.recipe.title),
            ),
            DayCard(
              day: PlanDay(
                day: 3,
                date: DateTime(2026, 12, 16),
                meals: [detail.schedule.last.meals.first],
              ),
              onReplace: null,
              onView: (meal) => viewed.add(meal.recipe.title),
            ),
          ],
        ),
      );

      expect(find.text('Day 1'), findsOneWidget);
      expect(find.text('Mon, 14 Dec'), findsOneWidget);
      expect(find.text('1,350 kcal'), findsOneWidget);
      expect(find.text('BREAKFAST'), findsNWidgets(2));
      expect(find.text('20 min · 450 kcal'), findsNWidgets(4));
      expect(find.text('P 21.4 g · C 50.0 g · F 12.4 g'), findsNWidgets(4));

      await tester.tap(find.text('Replace').first);
      await tester.tap(find.text('View').first);
      await tester.tap(find.text('View').at(2));
      await tester.tap(find.text('Replace').last);
      await tester.tap(find.text('View').last);
      expect(replaced, ['Overnight oats']);
      expect(viewed, ['Overnight oats', 'Banana pancakes']);
    });

    testWidgets('replace options and recipe panels', (tester) async {
      var chosen = 0;
      await pumpBody(
        tester,
        Column(
          children: [
            ReplaceOptionCard(
              option: ReplacementOption(recipe: recipe),
              onChoose: () => chosen++,
            ),
            ReplaceOptionCard(
              option: const ReplacementOption(
                recipe: RecipeSummary(id: 9, title: 'Plain toast'),
              ),
              busy: true,
              onChoose: () => chosen++,
            ),
            const RecipePanel(title: 'Steps', children: [Text('1.  Cook.')]),
          ],
        ),
      );

      expect(find.text('20 min · 450 kcal · P 21 g'), findsOneWidget);
      expect(find.text('Fits your diet'), findsNWidgets(2));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.text('Choose').first);
      expect(chosen, 1);
      expect(find.text('1.  Cook.'), findsOneWidget);
    });

    test('spaced puts a gap between children only', () {
      expect(spaced(const []), isEmpty);
      final items = spaced(const [Text('a'), Text('b')], 4);
      expect(items, hasLength(3));
      expect((items[1] as SizedBox).height, 4);
    });
  });
}
