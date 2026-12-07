import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonfed_mobile/core/responsive/responsive_layout.dart';
import 'package:spoonfed_mobile/core/theme/app_theme.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_controls.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_layouts.dart';

const widths = [320.0, 390.0, 430.0, 768.0, 1024.0, 1440.0];

void main() {
  testWidgets(
    'Grid, card controls and wrapped chips follow local constraints at large text sizes',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const card = ValueKey('card'),
          field = ValueKey('field'),
          button = ValueKey('button');
      for (final width in widths) {
        tester.view.physicalSize = Size(width, 844);
        final parent = math.min(width - 48, 700.0);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.mobile,
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(1.8)),
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: Center(
                      child: SizedBox(
                        width: parent,
                        child: ResponsiveGrid(
                          minItemWidth: 220,
                          children: [
                            Card(
                              key: card,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const SpoonFeedField(
                                    key: field,
                                    label: 'Search library',
                                  ),
                                  FilledButton(
                                    key: button,
                                    onPressed: () {},
                                    child: const Text('Confirm this selection'),
                                  ),
                                  const SpoonFeedImage(
                                    label: 'No image available',
                                  ),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final name in [
                                        'Category',
                                        'Preferences',
                                        'Restrictions',
                                      ])
                                        Chip(label: Text(name)),
                                    ],
                                  ),
                                  SpoonFeedNavigationRow(
                                    title: 'Open details',
                                    description: 'Additional information',
                                    leading: Icons.info,
                                    onTap: () {},
                                    action: TextButton(
                                      onPressed: () {},
                                      child: const Text('More information'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Card(child: Text('Second card')),
                            const Card(child: Text('Third card')),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final columns = ((parent + 12) / 232).floor().clamp(1, 3);
        final cell = (parent - (columns - 1) * 12) / columns;
        for (final key in [card, field, button]) {
          expect(tester.getSize(find.byKey(key)).width, closeTo(cell, .01));
        }
        final chips = find.byType(Chip);
        expect(
          tester.getTopLeft(chips.last).dy,
          greaterThan(tester.getTopLeft(chips.first).dy),
        );
        final picture = tester.getSize(find.byType(SpoonFeedImage));
        expect(picture.aspectRatio, closeTo(4 / 3, .01));
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Auth hero spans window while form and scrollable dialog stay locally bounded',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final width in widths) {
        tester.view.physicalSize = Size(width, 844);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.mobile,
            home: SpoonFeedAuthLayout(
              child: Builder(
                builder: (context) => FilledButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      scrollable: true,
                      title: const Text('Options'),
                      content: const SizedBox(height: 1200, width: 1200),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        expect(tester.getSize(find.byType(ColoredBox).last).width, width);
        expect(
          tester.getSize(find.byType(FilledButton)).width,
          math.min(width - 2 * AppBreakpoint.fromWidth(width).gutter, 480),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        final dialogMaterial = find
            .descendant(
              of: find.byType(Dialog),
              matching: find.byType(Material),
            )
            .first;
        expect(
          tester.getSize(dialogMaterial).width,
          lessThanOrEqualTo(math.min(560, width - 48)),
        );
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
      }
    },
  );
}
