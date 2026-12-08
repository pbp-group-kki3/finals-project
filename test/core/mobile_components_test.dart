import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonfed_mobile/core/theme/app_theme.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_actions.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_chips.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_search.dart';
import 'mobile_components_preview.dart';

void main() {
  testWidgets('Workflow, title, chips and centered dialog at six widths', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final width in [320.0, 390.0, 430.0, 768.0, 1024.0, 1440.0]) {
      t.view.physicalSize = Size(width, 844);
      await t.pumpWidget(
        MaterialApp(theme: AppTheme.mobile, home: const CorePreview()),
      );
      await t.pumpAndSettle();
      expect(
        t.getCenter(find.text('Back')).dy,
        lessThan(t.getCenter(find.text('Component preview')).dy),
      );
      expect(
        t.getCenter(find.text('Component preview')).dy,
        t.getCenter(find.byTooltip('Save selection')).dy,
      );
      expect(t.getSize(find.byType(SpoonFeedSearchField)).height, 44);
      expect(t.getSize(find.byType(SpoonFeedChip).first).height, 34);
      expect(
        t.getBottomRight(find.widgetWithText(MobileAction, 'Apply')).dy,
        820,
      );
      await t.tap(find.byTooltip('Save selection'));
      await t.pumpAndSettle();
      final surface = find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first;
      final rect = t.getRect(surface);
      expect(rect.center, Offset(width / 2, 422));
      expect(rect.width, lessThanOrEqualTo(560));
      expect(rect.height, lessThan(240));
      if (width == 390) expect(rect.width, 342);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }
    await t.tap(find.byTooltip('Save selection'));
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('Apply')),
    );
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.bookmark), findsOneWidget);
  });
  testWidgets(
    'Search supports submit, keyboard submit, clear and disabled input',
    (t) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var submitted = '', cleared = 0;
      Widget field(bool enabled) => MaterialApp(
        home: Scaffold(
          body: SpoonFeedSearchField(
            controller: controller,
            enabled: enabled,
            onSubmitted: (v) => submitted = v,
            onClear: () => cleared++,
          ),
        ),
      );
      await t.pumpWidget(field(true));
      await t.enterText(find.byType(TextField), 'milk');
      await t.pump();
      await t.tap(find.byTooltip('Submit search'));
      expect(submitted, 'milk');
      await t.enterText(find.byType(TextField), 'bread');
      await t.testTextInput.receiveAction(TextInputAction.search);
      expect(submitted, 'bread');
      await t.tap(find.byTooltip('Clear search'));
      await t.pump();
      expect(controller.text, '');
      expect(cleared, 1);
      await t.pumpWidget(field(false));
      expect(t.widget<TextField>(find.byType(TextField)).enabled, false);
    },
  );
  testWidgets('Narrow actions stack, chips wrap, disabled actions stay inert', (
    t,
  ) async {
    var removed = false;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 125,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SpoonFeedChipGroup(
                    children: [
                      SpoonFeedChip(label: 'Option one', onPressed: () {}),
                      SpoonFeedChip(
                        label: 'Remove me',
                        removable: true,
                        onPressed: () => removed = true,
                      ),
                    ],
                  ),
                  SpoonFeedActionRow(
                    secondary: MobileAction(
                      'Discard changes',
                      () {},
                      style: MobileActionStyle.secondary,
                    ),
                    primary: const MobileAction('Save changes', null),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(
      t.getCenter(find.text('Option one')).dy,
      lessThan(t.getCenter(find.text('Remove me')).dy),
    );
    expect(
      t.getCenter(find.text('Discard changes')).dy,
      lessThan(t.getCenter(find.text('Save changes')).dy),
    );
    expect(
      t
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Save changes'),
          )
          .onPressed,
      isNull,
    );
    await t.tap(find.text('Remove me'));
    expect(removed, true);
  });
  testWidgets(
    'Workflow footer clears the keyboard and preserves scrollable content',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: List.generate(50, (i) => Text('Field $i')),
            ),
            bottomNavigationBar: SpoonFeedWorkflowActions(
              primary: MobileAction('Continue', () {}),
            ),
          ),
        ),
      );
      final button = find.widgetWithText(MobileAction, 'Continue');
      expect(t.getBottomLeft(button).dy, 828);
      t.view.viewInsets = const FakeViewPadding(bottom: 260);
      await t.pump();
      expect(t.getBottomLeft(button).dy, 568);
      await t.drag(find.byType(ListView), const Offset(0, -1200));
      await t.pumpAndSettle();
      expect(find.text('Field 49'), findsOneWidget);
    },
  );
}
