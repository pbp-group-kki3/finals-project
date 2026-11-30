import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonfed_mobile/main.dart';

void main() {
  testWidgets('App launches and renders navigation items', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    // Verify that the title and bottom navigation destinations exist.
    expect(find.text('Discover'), findsWidgets);
    expect(find.text('Daily'), findsOneWidget);
    expect(find.text('Plan'), findsOneWidget);
    expect(find.text('Compare'), findsOneWidget);
    expect(find.text('Blog'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    // Tap on the 'Daily' (Food of the Day) destination.
    await tester.tap(find.byIcon(Icons.restaurant));
    await tester.pump();

    // Verify navigation works.
    expect(find.text('Food of the Day'), findsOneWidget);
  });
}
