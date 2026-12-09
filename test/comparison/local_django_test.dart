@TestOn('vm')
library;

import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:spoonfed_mobile/core/theme/app_theme.dart';
import 'package:spoonfed_mobile/features/comparison/controllers/comparison_controller.dart';
import 'package:spoonfed_mobile/features/comparison/screens/saved_comparisons_page.dart';
import 'package:spoonfed_mobile/features/main/screens/discover_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:spoonfed_mobile/features/comparison/data/comparison_api.dart';

// The production login and cookie handling run normally. Only device storage
// is replaced for the short-lived test process.
class _TestSession extends CookieRequest {
  @override
  Future<void> init() async {}
  @override
  Future<void> persist(String cookies) async {}
}

// Widget tests normally replace sockets and timers. Execute only the local
// network transport on the real event loop so widget actions can drive Django.
class _LoopbackSockets extends HttpOverrides {}

class _NetworkClient extends http.BaseClient {
  _NetworkClient(this.zone, this.client);
  final Zone zone;
  final http.Client client;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      zone.run(() async {
        final response = await client.send(request);
        return http.StreamedResponse(
          Stream.value(await response.stream.toBytes()),
          response.statusCode,
          headers: response.headers,
        );
      });
  @override
  void close() => client.close();
}

class _DiscoverySession extends _TestSession {
  _DiscoverySession(this.base, this.zone);
  final String base;
  final Zone zone;
  @override
  Future<dynamic> get(String url) {
    final uri = Uri.parse(url);
    if (uri.path == '/api/food-of-the-day/') {
      return Future.value({'today': null, 'past_meals': []});
    }
    return zone.run(
      () => super.get(
        Uri.parse(base)
            .replace(path: uri.path, query: uri.hasQuery ? uri.query : null)
            .toString(),
      ),
    );
  }
}

Future<void> _until(WidgetTester t, Finder finder) async {
  for (var i = 0; i < 100; i++) {
    await t.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
  }
  expect(finder, findsWidgets);
}

void main() {
  final server = Platform.environment['COMPARISON_TEST_SERVER'];
  test(
    'public preview against the running development server',
    () => HttpOverrides.runWithHttpOverrides(() async {
      final api = ComparisonApi(_TestSession());
      addTearDown(api.close);
      const ids = ['8998009010637', '8993351121307'];
      final result = await api.preview(ids);
      expect(
        result.unavailable,
        isEmpty,
        reason: 'Some products were unavailable from Django.',
      );
      expect(result.products.map((p) => p.id), ids);
      expect(
        result.sections
            .expand((s) => s.metrics)
            .where((r) => r.label == 'Green-Score'),
        hasLength(1),
      );
    }, _LoopbackSockets()),
    skip: Platform.environment['COMPARISON_LIVE_PREVIEW'] != '1',
  );
  test(
    'Flutter uses a Django login session for the complete comparison lifecycle',
    () => HttpOverrides.runWithHttpOverrides(() async {
      final session = _TestSession();
      final api = ComparisonApi(session, baseUrl: server!);
      addTearDown(api.close);
      final preview = await api.preview(['002', '001', '003']);
      expect(preview.products.map((p) => p.id), ['002', '001']);
      expect(preview.unavailable, ['003']);
      final green = preview.sections.first.metrics.singleWhere(
        (m) => m.label == 'Green-Score',
      );
      expect(green.values, {'002': 'F', '001': 'A+'});
      expect(green.better, {'001'});
      await session.login('$server/api/auth/login/', {
        'username': 'comparison-test',
        'password': Platform.environment['COMPARISON_TEST_PASSWORD']!,
      });
      expect(session.loggedIn, isTrue);
      final saved = await api.save(['002', '001'], 'Breakfast', 'Draft');
      final retry = await api.save(['002', '001'], 'Second tap', '');
      expect(retry.id, saved.id);
      expect((await api.list()).single.id, saved.id);
      final reopened = await api.detail(saved.id);
      expect(reopened.record.products.map((p) => p.id), ['002', '001']);
      expect(reopened.result.products.first.name, 'Oat drink');
      expect(
        (await api.edit(saved.id, 'Updated', 'Confirmed')).notes,
        'Confirmed',
      );
      expect((await api.detail(saved.id)).record.name, 'Updated');
      await api.delete(saved.id);
      expect(await api.list(), isEmpty);
      await expectLater(
        api.detail(saved.id),
        throwsA(isA<ComparisonFailure>()),
      );
    }, _LoopbackSockets()),
    skip: server == null
        ? 'Run via run_local_django.py with the Django virtualenv.'
        : false,
  );
  testWidgets(
    'Discovery, save, reopen, edit and delete use the local Django server',
    (t) async {
      late final _DiscoverySession session;
      late final ComparisonApi api;
      await t.runAsync(
        () => HttpOverrides.runWithHttpOverrides(() async {
          session = _DiscoverySession(server!, Zone.current);
          await session.login('$server/api/auth/login/', {
            'username': 'comparison-test',
            'password': Platform.environment['COMPARISON_TEST_PASSWORD']!,
          });
          api = ComparisonApi(
            session,
            baseUrl: server,
            client: _NetworkClient(Zone.current, http.Client()),
          );
        }, _LoopbackSockets()),
      );
      expect(session.loggedIn, isTrue);
      final store = ComparisonController(
        api,
        sessionIdentity: () =>
            session.loggedIn ? session.jsonData['username'] : null,
      );
      addTearDown(api.close);
      addTearDown(store.dispose);
      Widget host(Widget page) => MultiProvider(
        providers: [
          Provider<CookieRequest>.value(value: session),
          ChangeNotifierProvider.value(value: store),
        ],
        child: MaterialApp(
          theme: AppTheme.mobile,
          home: Scaffold(body: page),
        ),
      );
      await t.pumpWidget(host(const DiscoverPage()));
      await _until(t, find.text('Milk'));
      for (final id in ['001', '002']) {
        final button = find.descendant(
          of: find.byKey(ValueKey(id)),
          matching: find.text('+ Compare'),
        );
        await t.ensureVisible(button);
        await t.pumpAndSettle();
        await t.tap(button);
        await t.pumpAndSettle();
      }
      await t.drag(find.byType(SnackBar), const Offset(0, 150));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Compare now'));
      await t.pumpAndSettle();
      await t.tap(find.text('Compare now'));
      await _until(t, find.byTooltip('Save comparison'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Save comparison'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'UI breakfast');
      await t.tap(find.widgetWithText(FilledButton, 'Save'));
      await _until(t, find.byTooltip('Saved comparison'));
      await t.pumpAndSettle();
      // Profile navigation is owned by the Profile module. Open its public destination.
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(host(const SavedComparisonsPage()));
      await _until(t, find.text('UI breakfast'));
      await t.tap(find.text('UI breakfast'));
      await _until(t, find.text('Edit details'));
      await t.pumpAndSettle();
      await t.tap(find.text('Edit details'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'UI edited');
      await t.tap(find.widgetWithText(FilledButton, 'Save changes'));
      await _until(t, find.text('UI edited').hitTestable());
      await t.pumpAndSettle();
      await t.tap(find.text('Back to Saved'));
      await _until(t, find.byTooltip('Delete UI edited'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Delete UI edited'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Delete comparison'));
      await _until(t, find.text('No saved comparisons yet.'));
      await t.pumpAndSettle();
    },
    skip: server == null,
  );
}
