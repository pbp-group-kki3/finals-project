@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:spoonfed_mobile/core/theme/app_theme.dart';
import 'package:spoonfed_mobile/features/comparison/controllers/comparison_controller.dart';
import 'package:spoonfed_mobile/features/comparison/services/comparison_api.dart';
import 'package:spoonfed_mobile/features/comparison/services/comparison_models.dart';
import 'package:spoonfed_mobile/features/comparison/screens/comparison_page.dart';

void main() {
  testWidgets(
    'API results render at eight mobile and tablet widths with long names, missing images and missing metrics',
    (t) async {
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final session = CookieRequest()..initialized = true;
      final products = [
        {
          'barcode': '001',
          'name': 'Unsweetened vanilla oat drink with added calcium',
          'brand': 'Morning Oats',
          'image_url': null,
        },
        {
          'barcode': '002',
          'name': 'Whole milk',
          'brand': 'Dairy',
          'image_url': null,
        },
        {
          'barcode': '003',
          'name': 'Almond drink',
          'brand': 'Orchard',
          'image_url': null,
        },
      ];
      final api = ComparisonApi(
        session,
        client: MockClient(
          (request) async => http.Response(
            jsonEncode({
              'products': products,
              'unavailable_barcodes': [],
              'sections': [
                {
                  'title': 'Scores',
                  'rows': [
                    {
                      'label': 'Green-Score',
                      'cells': [
                        {'display': 'A+', 'is_better': true},
                        {'display': 'F', 'is_better': false},
                        {'display': 'Not available', 'is_better': false},
                      ],
                    },
                  ],
                },
              ],
            }),
            200,
          ),
        ),
      );
      final store = ComparisonController(api, sessionIdentity: () => null);
      addTearDown(api.close);
      addTearDown(store.dispose);
      for (final p in products) {
        final id = p['barcode']!;
        store.add(ComparisonProduct(id, id, id, id));
      }
      final evidence = Platform.environment['COMPARISON_RENDER_DIR'];
      if (evidence != null) {
        await t.runAsync(() async {
          for (final (family, file) in [
            ('SpoonFeed Inter', 'lib/core/theme/fonts/Inter.ttf'),
            ('SpoonFeed Young Serif', 'lib/core/theme/fonts/YoungSerif.ttf'),
            ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
          ]) {
            await (FontLoader(family)..addFont(rootBundle.load(file))).load();
          }
        });
      }
      final boundary = GlobalKey();
      for (final width in [320, 360, 390, 430, 600, 768, 1024, 1440]) {
        t.view.physicalSize = Size(width.toDouble(), width == 1024 ? 600 : 900);
        await t.pumpWidget(
          RepaintBoundary(
            key: boundary,
            child: MaterialApp(
              key: ValueKey(width),
              debugShowCheckedModeBanner: false,
              theme: AppTheme.mobile,
              home: ComparisonPage(controller: store),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(
          find.text('Unsweetened vanilla oat drink with added calcium'),
          findsOneWidget,
        );
        if (find.text('✓ Better').evaluate().isEmpty) {
          await t.drag(
            find.byKey(const ValueKey('comparison-vertical')),
            const Offset(0, -280),
          );
          await t.pumpAndSettle();
        }
        expect(find.text('✓ Better'), findsOneWidget);
        expect(find.text('Not available'), findsOneWidget);
        expect(t.takeException(), isNull);
        if (evidence != null && (width == 390 || width == 768)) {
          await t.runAsync(() async {
            final box =
                boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await box.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            image.dispose();
            await Directory(evidence).create(recursive: true);
            await File(
              '$evidence/comparison-$width.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
          });
        }
      }
    },
  );
}
