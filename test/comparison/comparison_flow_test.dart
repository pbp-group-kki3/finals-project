import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart' hide ComparisonResult;
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:spoonfed_mobile/core/theme/app_theme.dart';
import 'package:spoonfed_mobile/features/comparison/controllers/comparison_controller.dart';
import 'package:spoonfed_mobile/features/comparison/services/comparison_api.dart';
import 'package:spoonfed_mobile/features/comparison/services/comparison_models.dart';
import 'package:spoonfed_mobile/features/comparison/services/comparison_fixtures.dart';
import 'package:spoonfed_mobile/features/comparison/screens/comparison_page.dart';
import 'package:spoonfed_mobile/features/comparison/screens/saved_comparisons_page.dart';
import 'package:spoonfed_mobile/features/comparison/widgets/comparison_tray.dart';
import 'package:spoonfed_mobile/features/main/screens/discover_page.dart';
import '../discover_test.dart' show FakeRequest, listBody, card;
import 'fixture_repository.dart';

class _ControlledRepository extends FixtureRepository {
  bool failPreview = true, failMutation = true;
  int previews = 0, saves = 0;
  Completer<void>? wait;
  @override
  Future<ComparisonResult> preview(List<String> ids) async {
    previews++;
    if (failPreview) throw const ComparisonFailure('Products unavailable.');
    return super.preview(ids);
  }

  Future<void> submit() async {
    await wait?.future;
    if (failMutation) throw const ComparisonFailure('Please retry.');
  }

  @override
  Future<SavedComparison> save(
    List<String> ids,
    String name,
    String notes,
  ) async {
    saves++;
    await submit();
    return super.save(ids, name, notes);
  }

  @override
  Future<SavedComparison> edit(int id, String name, String notes) async {
    await submit();
    return super.edit(id, name, notes);
  }

  @override
  Future<void> delete(int id) async {
    await submit();
    await super.delete(id);
  }
}

void main() {
  testWidgets('tray fades in on first selection and respects reduced motion', (
    t,
  ) async {
    final store = ComparisonController(
      FixtureRepository(),
      sessionIdentity: () => null,
    );
    addTearDown(store.dispose);
    for (final reduced in [false, true]) {
      store.clear();
      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Scaffold(
              body: ComparisonTray(controller: store, onCompare: () {}),
            ),
          ),
        ),
      );
      store.add(fixtureProducts.first);
      await t.pump();
      final fade = find
          .descendant(
            of: find.byType(ComparisonTray),
            matching: find.byType(Opacity),
          )
          .first;
      if (reduced) {
        expect(t.widget<Opacity>(fade).opacity, 1);
      } else {
        await t.pump(const Duration(milliseconds: 80));
        expect(t.widget<Opacity>(fade).opacity, inExclusiveRange(0, 1));
      }
      await t.pumpAndSettle();
      expect(t.widget<Opacity>(fade).opacity, 1);
    }
  });
  test(
    'overlapping previews share a request; failure and lineup changes allow retry',
    () async {
      final api = _ControlledRepository();
      final store = ComparisonController(api, sessionIdentity: () => null);
      addTearDown(store.dispose);
      store.replaceSelection(fixtureProducts.take(2));
      final first = store.preview();
      expect(store.preview(), same(first));
      await expectLater(first, throwsA(isA<ComparisonFailure>()));
      api.failPreview = false;
      final second = store.preview();
      store.add(fixtureProducts.last);
      final third = store.preview();
      await second;
      expect((await third).products.length, 3);
      expect(api.previews, 3);
    },
  );
  testWidgets(
    'Discovery tray opens its exact lineup, retries and removes locally',
    (t) async {
      final api = _ControlledRepository();
      final store = ComparisonController(api, sessionIdentity: () => 'member');
      final request = FakeRequest(
        onGet: (_) async => listBody([
          card('001', 'First product'),
          card('002', 'Second product'),
        ]),
      )..loggedIn = true;
      await t.pumpWidget(
        MultiProvider(
          providers: [
            Provider<CookieRequest>.value(value: request),
            ChangeNotifierProvider.value(value: store),
          ],
          child: MaterialApp(
            theme: AppTheme.mobile,
            home: const Scaffold(body: DiscoverPage()),
          ),
        ),
      );
      await t.pumpAndSettle();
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
      expect(store.selected.map((p) => p.id), ['001', '002']);
      expect(find.byType(SnackBar), findsNothing);
      await t.ensureVisible(find.text('Compare now'));
      await t.pumpAndSettle();
      await t.tap(find.text('Compare now'));
      await t.pumpAndSettle();
      expect(find.text('Products unavailable.'), findsOneWidget);
      api.failPreview = false;
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.byType(ComparisonPage), findsOneWidget);
      await t.tap(find.byTooltip('Remove 001'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Remove product'));
      await t.pumpAndSettle();
      expect(store.selected.single.id, '002');
      expect(api.previews, 2);
      await t.tap(find.text('Back'));
      await t.pumpAndSettle();
      expect(find.text('1 of 3 selected'), findsOneWidget);
    },
  );

  testWidgets(
    'saving with a keyboard inset keeps feedback tied to the submitted lineup',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(360, 760);
      addTearDown(t.view.reset);
      final api = _ControlledRepository()
        ..failPreview = false
        ..failMutation = false
        ..wait = Completer<void>();
      final store = ComparisonController(api, sessionIdentity: () => 'member');
      addTearDown(store.dispose);
      store.replaceSelection(fixtureProducts.take(2));
      final submitted = store.selected.map((p) => p.id).toList();
      await t.pumpWidget(
        Provider<CookieRequest>.value(
          value: CookieRequest()..loggedIn = true,
          child: MaterialApp(home: ComparisonPage(controller: store)),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Save comparison'));
      await t.pumpAndSettle();
      final field = find.byType(TextField).first;
      await t.enterText(field, 'Original pair');
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      await t.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, 'Save');
      expect(t.getBottomLeft(save).dy, lessThanOrEqualTo(460));
      await t.tap(save);
      await t.pump();
      store.add(fixtureProducts.last);
      api.wait!.complete();
      await t.pumpAndSettle();
      expect(store.saved.single.products.map((p) => p.id), submitted);
      expect(store.isSaved, isFalse);
      expect(find.text('Previous selection saved.'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'save, edit and delete retain inputs and records across request failures',
    (t) async {
      final api = _ControlledRepository()..failPreview = false;
      final store = ComparisonController(api, sessionIdentity: () => 'member');
      for (final p in fixtureProducts.take(2)) {
        store.add(p);
      }
      final session = CookieRequest()..loggedIn = true;
      Widget host(Widget page) => Provider<CookieRequest>.value(
        value: session,
        child: MaterialApp(theme: AppTheme.mobile, home: page),
      );
      await t.pumpWidget(host(ComparisonPage(controller: store)));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Save comparison'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'Pair');
      await t.enterText(find.byType(TextField).last, 'Keep notes');
      api.wait = Completer<void>();
      await t.tap(find.widgetWithText(FilledButton, 'Save'));
      await t.pump();
      expect(
        t
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Saving…'))
            .onPressed,
        isNull,
      );
      expect(api.saves, 1);
      expect(store.isSaved, isFalse);
      api.wait!.complete();
      await t.pumpAndSettle();
      expect(find.text('Please retry.'), findsOneWidget);
      expect(find.text('Keep notes'), findsOneWidget);
      expect(store.saved, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
      api.failMutation = false;
      await t.tap(find.widgetWithText(FilledButton, 'Save'));
      await t.pumpAndSettle();
      expect(store.isSaved, isTrue);
      final notice = t.widget<SnackBar>(find.byType(SnackBar));
      await t.pump(notice.duration);
      await t.pumpAndSettle();
      await t.pumpWidget(host(SavedComparisonsPage(controller: store)));
      await t.pumpAndSettle();
      await t.tap(find.text('Pair'));
      await t.pumpAndSettle();
      await t.tap(find.text('Edit details'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'Edited');
      api.failMutation = true;
      await t.tap(find.text('Save changes'));
      await t.pumpAndSettle();
      expect(find.text('Edited'), findsOneWidget);
      expect(store.saved.single.name, 'Pair');
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      await t.tap(find.text('Back'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Delete Pair'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Delete comparison'));
      await t.pumpAndSettle();
      expect(find.text('Please retry.'), findsOneWidget);
      expect(store.saved.single.name, 'Pair');
      api.failMutation = false;
      await t.tap(find.widgetWithText(FilledButton, 'Delete comparison'));
      await t.pumpAndSettle();
      expect(find.text('No saved comparisons yet.'), findsOneWidget);
    },
  );
}
