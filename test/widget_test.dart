import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:spoonfed_mobile/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('AppShell renders SpoonFeed navigation tabs', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Discover Module'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
