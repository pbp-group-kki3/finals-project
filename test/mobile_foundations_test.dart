import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_controls.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_navigation.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_layouts.dart';

void main() {
  testWidgets(
    'Centered header and floating capsule adapt to mobile and wide windows',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      for (final width in [320.0, 390.0, 430.0, 768.0, 1024.0, 1440.0]) {
        tester.view.physicalSize = Size(width, 844);
        await tester.pumpWidget(
          MaterialApp(
            home: SpoonFeedPrimaryLayout(
              selected: PrimaryDestination.discovery,
              onSelected: (_) {},
              child: const SizedBox.expand(),
            ),
          ),
        );
        final logo = find.byType(SvgPicture);
        expect(tester.getSize(logo), const Size(190, 51));
        expect(tester.getCenter(logo), Offset(width / 2, 39));
        final bar = find.byType(SpoonFeedFloatingNavBar);
        final navWidth = (width - 48).clamp(0.0, 560.0);
        expect(tester.getSize(find.byType(SpoonFeedHeader)), Size(width, 78));
        expect(tester.getSize(bar), Size(navWidth, 63));
        expect(tester.getBottomLeft(bar), Offset((width - navWidth) / 2, 820));
      }
    },
  );
  testWidgets(
    'Indicator moves independently and reduced motion selects immediately',
    (tester) async {
      var tab = PrimaryDestination.discovery;
      var reduced = false;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, update) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: SpoonFeedPrimaryLayout(
                selected: tab,
                onSelected: (next) => update(() => tab = next),
                child: const SizedBox(),
              ),
            ),
          ),
        ),
      );
      final indicator = find.byKey(const ValueKey('navigation-indicator'));
      double x() => tester.getTopLeft(indicator).dx;
      final start = x();
      final cell = tester.getSize(indicator).width;
      final icon = find.byIcon(PrimaryDestination.mealPlan.icon);
      final center = tester.getCenter(icon);
      await tester.tap(icon);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(x(), inExclusiveRange(start, start + cell));
      expect(tester.getCenter(icon), center);
      await tester.pump(const Duration(milliseconds: 190));
      expect(x(), greaterThan(start + cell));
      await tester.pumpAndSettle();
      expect(x(), start + cell);
      reduced = true;
      await tester.tap(find.byIcon(PrimaryDestination.profile.icon));
      await tester.pump();
      await tester.pump();
      expect(x(), start + 3 * cell);
    },
  );
  testWidgets(
    'Resizing mid-transition keeps the indicator inside the current bar',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 844);
      addTearDown(tester.view.reset);
      var selected = PrimaryDestination.discovery;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => SpoonFeedPrimaryLayout(
              selected: selected,
              onSelected: (tab) => setState(() => selected = tab),
              child: const SizedBox(),
            ),
          ),
        ),
      );
      await tester.tap(find.byIcon(PrimaryDestination.profile.icon));
      await tester.pump();
      final indicator = find.byKey(const ValueKey('navigation-indicator'));
      for (final width in [1024.0, 768.0, 430.0, 390.0, 320.0, 160.0]) {
        tester.view.physicalSize = Size(width, 844);
        await tester.pump(const Duration(milliseconds: 45));
        final bar = tester.getRect(find.byType(SpoonFeedFloatingNavBar));
        final pill = tester.getRect(indicator);
        expect(pill.width, closeTo((bar.width - 10) / 4, .001));
        expect(pill.left, greaterThanOrEqualTo(bar.left + 5));
        expect(pill.right, lessThanOrEqualTo(bar.right - 5));
      }
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(indicator).dx,
        tester.getCenter(find.byIcon(PrimaryDestination.profile.icon)).dx,
      );
    },
  );
  testWidgets('Back is labeled, tappable, and invokes its callback', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SpoonFeedSecondaryLayout(
          title: 'Details',
          onBack: () => taps++,
          child: const SizedBox(),
        ),
      ),
    );
    final back = find.byType(SpoonFeedBack);
    expect(tester.getSize(back).height, greaterThanOrEqualTo(44));
    await tester.tap(find.text('Back'));
    expect(taps, 1);
  });
}
