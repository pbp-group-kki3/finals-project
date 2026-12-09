import 'fixture_repository.dart';
import 'package:spoonfed_mobile/features/comparison/widgets/comparison_table.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:spoonfed_mobile/features/main/models/product.dart';
import 'package:spoonfed_mobile/features/main/providers/discover_provider.dart';
import 'package:spoonfed_mobile/features/main/services/product_service.dart';
import 'package:spoonfed_mobile/features/comparison/services/discovery_comparison_product.dart';
import 'package:spoonfed_mobile/features/main/widgets/product_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:spoonfed_mobile/core/theme/app_theme.dart';
import 'package:spoonfed_mobile/features/main/screens/product_detail_page.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_controls.dart';
import 'package:spoonfed_mobile/features/comparison/controllers/comparison_controller.dart';
import 'package:spoonfed_mobile/features/comparison/services/comparison_fixtures.dart';
import 'package:spoonfed_mobile/features/comparison/services/comparison_models.dart';
import 'package:spoonfed_mobile/features/comparison/screens/comparison_page.dart';
import 'package:spoonfed_mobile/features/comparison/screens/saved_comparisons_page.dart';
import 'package:spoonfed_mobile/features/comparison/widgets/comparison_tray.dart';

ComparisonController lineup(int count) {
  final store = ComparisonController(
    FixtureRepository(),
    sessionIdentity: () => 'test-user',
  );
  for (final p in fixtureProducts.take(count)) {
    store.add(p);
  }
  return store;
}

Widget host(Widget child, {bool member = true}) =>
    Provider<CookieRequest>.value(
      value: CookieRequest()..loggedIn = member,
      child: MaterialApp(theme: AppTheme.mobile, home: child),
    );

class _FavoriteService extends ProductService {
  _FavoriteService() : super(CookieRequest()..loggedIn = true);
  final reply = Completer<ProductResult<bool>>();
  @override
  Future<ProductResult<bool>> toggleFavorite(Product product) => reply.future;
}

void main() {
  testWidgets(
    'Delete and Details backgrounds align inside the card action row',
    (t) async {
      await t.pumpWidget(host(ComparisonPage(controller: lineup(2))));
      await t.pump();
      final details = find.byType(ProductDetailsButton).first;
      final green = t.getRect(
        find.descendant(of: details, matching: find.byType(Material)).first,
      );
      final remove = find.byTooltip('Remove Ultra Milk Low Fat');
      final stack = find
          .ancestor(of: remove, matching: find.byType(Stack))
          .first;
      final gray = t.getRect(
        find.descendant(of: stack, matching: find.byType(DecoratedBox)).first,
      );
      expect(green.height, 36);
      expect(gray.top, green.top);
      expect(gray.bottom, green.bottom);
      expect(t.getSize(remove), const Size(44, 44));
    },
  );
  testWidgets('Guest dismissal preserves the heart, bookmark, and comparison', (
    t,
  ) async {
    final c = lineup(2);
    await t.pumpWidget(host(ComparisonPage(controller: c), member: false));
    await t.pump();
    await t.tap(find.byType(ProductDetailsButton).first);
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.favorite_border));
    await t.pumpAndSettle();
    expect(
      find.text('Log in to save products to your favorites.'),
      findsOneWidget,
    );
    await t.tap(find.text('Not now'));
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    await t.tap(find.byTooltip('Close product details'));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.bookmark_border));
    await t.pumpAndSettle();
    expect(find.text('Log in to continue'), findsOneWidget);
    await t.tap(find.text('Not now'));
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.bookmark_border), findsOneWidget);
    expect(c.saved, isEmpty);
    expect(c.selected, fixtureProducts.take(2));
  });

  testWidgets('Member heart waits for Discovery to confirm the favorite', (
    t,
  ) async {
    final service = _FavoriteService();
    final p = Product.fromJson({'barcode': '00123', 'name': 'Milk'});
    final discovery = DiscoverProvider(service)..products = [p];
    final c =
        ComparisonController(
            FixtureRepository(),
            sessionIdentity: () => 'test-user',
          )
          ..add(DiscoveryComparisonProduct.fromProduct(p)!)
          ..add(fixtureProducts.first);
    await t.pumpWidget(
      ChangeNotifierProvider<DiscoverProvider>.value(
        value: discovery,
        child: host(ComparisonPage(controller: c)),
      ),
    );
    await t.pump();
    await t.tap(find.byType(ProductDetailsButton).first);
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.favorite_border));
    await t.pump();
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    service.reply.complete(const ProductResult.ok(true));
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(discovery.products.single.isFavorite, isTrue);
  });
  testWidgets(
    'Details opens the tapped product and closes back to the same lineup',
    (t) async {
      final controller = lineup(3);
      await t.pumpWidget(host(ComparisonPage(controller: controller)));
      await t.pump();
      await t.tap(find.text('Details').at(1));
      await t.pumpAndSettle();
      final dialog = find.byType(Dialog);
      expect(
        find.descendant(of: dialog, matching: find.byType(ProductDetailBody)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialog,
          matching: find.text(fixtureProducts[1].name),
        ),
        findsWidgets,
      );
      expect(
        find.descendant(of: dialog, matching: find.text('60 kcal')),
        findsOneWidget,
      );
      await t.tap(find.byTooltip('Close product details'));
      await t.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(controller.selected, orderedEquals(fixtureProducts));
    },
  );
  test('Selection limits, duplicate identity and saved snapshots', () async {
    final c = lineup(1);
    expect(c.add(fixtureProducts.first), SelectionResult.alreadySelected);
    expect(c.canCompare, isFalse);
    expect(await c.save('One', ''), isNull);
    c.add(fixtureProducts[1]);
    expect(c.canCompare, isTrue);
    expect(await c.save('   ', ''), isNull);
    final id = (await c.save(' Pair ', 'Notes'))!;
    expect(await c.save('Again', ''), id);
    c.add(fixtureProducts.last);
    expect(
      c.add(const ComparisonProduct('four', 'Four', 'Four', 'Four')),
      SelectionResult.limitReached,
    );
    c.remove('diamond');
    expect(c.selected.length, 2);
    c.clear();
    expect(c.canCompare, isFalse);
    expect(c.record(id)!.products.length, 2);
    expect(await c.edit(id, '', ''), isFalse);
    expect(await c.edit(id, 'New', 'Note'), isTrue);
    expect(c.record(id)!.name, 'New');
    await c.delete(id);
    expect(c.saved, isEmpty);
  });
  testWidgets(
    'Tray follows selection and exposes remove, clear, limit and compare actions',
    (t) async {
      final c = lineup(0);
      var opened = false;
      await t.pumpWidget(
        host(
          Scaffold(
            body: ComparisonTray(
              controller: c,
              onCompare: () => opened = true,
              limitReached: true,
            ),
          ),
        ),
      );
      await t.pump();
      expect(find.text('Compare now'), findsNothing);
      c.add(fixtureProducts.first);
      await t.pump();
      expect(
        t.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      c.add(fixtureProducts[1]);
      await t.pump();
      await t.tap(find.text('Compare now'));
      expect(opened, isTrue);
      c.add(fixtureProducts.last);
      await t.pump();
      expect(find.text('3 of 3 selected'), findsOneWidget);
      await t.ensureVisible(
        find.byTooltip('Remove Indomilk UHT Full Cream Plain'),
      );
      await t.tap(find.byTooltip('Remove Indomilk UHT Full Cream Plain'));
      await t.pump();
      expect(c.selected.length, 2);
      await t.tap(find.text('Clear all'));
      await t.pump();
      expect(find.text('Compare now'), findsNothing);
    },
  );
  testWidgets(
    'Tray wraps two slots above the third and expands into one desktop row',
    (t) async {
      final c = lineup(1);
      var adds = 0;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final width in [320.0, 390.0, 430.0, 768.0, 1024.0, 1440.0]) {
        t.view.physicalSize = Size(width, 844);
        await t.pumpWidget(
          host(
            Scaffold(
              body: Center(
                child: ComparisonTray(
                  controller: c,
                  onCompare: () {},
                  onAddProduct: () => adds++,
                ),
              ),
            ),
          ),
        );
        await t.pump();
        final tray = find.byType(ComparisonTray);
        expect(
          t
              .widget<Material>(
                find
                    .descendant(of: tray, matching: find.byType(Material))
                    .first,
              )
              .color,
          Colors.white,
        );
        expect(find.text('C'), findsOneWidget);
        expect(find.byTooltip('Remove Ultra Milk Low Fat'), findsOneWidget);
        final wide = width >= 1024;
        final empty = find.text(
          wide ? '+ Add a product to compare' : '+ Add product',
        );
        expect(empty, findsNWidgets(2));
        final count = find.text('1 of 3 selected'),
            compare = find.text('Compare now');
        if (!wide) {
          final first = t.getRect(find.byTooltip('Remove Ultra Milk Low Fat'));
          final second = t.getRect(empty.first);
          final third = t.getRect(empty.last);
          expect(first.center.dy, second.center.dy);
          expect(second.left, greaterThan(first.right));
          expect(third.top, greaterThan(second.bottom));
          expect(third.center.dx, lessThan(second.center.dx));
          expect(t.getBottomLeft(count).dy, lessThan(first.top));
          expect(t.getTopLeft(compare).dy, greaterThan(third.bottom));
          expect(
            find.descendant(of: tray, matching: find.byType(Scrollable)),
            findsNothing,
          );
        } else {
          expect(t.getCenter(empty.first).dx, lessThan(t.getCenter(count).dx));
        }
        await t.tap(empty.last);
        expect(t.takeException(), isNull);
      }
      expect(adds, 6);
    },
  );
  testWidgets(
    'Save dialog preserves both scroll offsets, selection and canceled draft',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      final c = lineup(3);
      await t.pumpWidget(host(ComparisonPage(controller: c)));
      await t.pump();
      final h = t
          .widget<SingleChildScrollView>(
            find.byKey(const ValueKey('comparison-horizontal')),
          )
          .controller!;
      final v = t
          .widget<ListView>(find.byKey(const ValueKey('comparison-vertical')))
          .controller!;
      h.jumpTo(100);
      v.jumpTo(120);
      await t.pump();
      await t.tap(find.byTooltip('Save comparison'));
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(ComparisonPage), findsOneWidget);
      final dialog = t.getRect(
        find
            .descendant(
              of: find.byType(Dialog),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(dialog.center, const Offset(195, 422));
      expect(dialog.width, lessThan(390));
      await t.enterText(find.byType(TextField).first, 'Discard me');
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(c.saved, isEmpty);
      expect(c.selected.length, 3);
      expect(h.offset, 100);
      expect(v.offset, 120);
    },
  );
  testWidgets(
    'Better labels keep eight pixels of trailing padding on active and saved cells',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 844);
      addTearDown(t.view.reset);
      final c = lineup(2);
      final saved = await c.save('Snapshot', '');
      c.add(fixtureProducts.last);
      const sections = [
        ComparisonSection('Scores', [
          ComparisonMetric(
            'Example',
            {
              'ultra': 'A long display value that wraps across multiple lines',
              'diamond': 'B',
            },
            betterAlongside: {
              'ultra': {'diamond'},
            },
          ),
        ]),
      ];
      for (final id in [null, saved]) {
        await t.pumpWidget(
          host(ComparisonPage(controller: c, savedId: id, sections: sections)),
        );
        await t.pump();
        expect(find.text('✓ Better'), findsOneWidget);
        for (final badge in find.text('✓ Better').evaluate()) {
          final label = find.byWidget(badge.widget);
          final row = find
              .ancestor(of: label, matching: find.byType(Row))
              .first;
          final cell = find
              .ancestor(of: row, matching: find.byType(Container))
              .first;
          expect(
            t.getRect(cell).right - t.getRect(label).right,
            closeTo(8, .001),
          );
          final value = find
              .descendant(of: row, matching: find.byType(Text))
              .first;
          expect(
            t.getRect(value).left - t.getRect(cell).left,
            closeTo(8, .001),
          );
          expect(
            t.getRect(value).right,
            lessThanOrEqualTo(t.getRect(label).left),
          );
        }
      }
    },
  );
  testWidgets('Two and three columns scroll together at all target widths', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final c = lineup(2);
    for (final count in [2, 3]) {
      if (count == 3) c.add(fixtureProducts.last);
      for (final width in [320.0, 390.0, 430.0, 768.0, 1024.0, 1440.0]) {
        t.view.physicalSize = Size(width, 844);
        await t.pumpWidget(
          host(ComparisonPage(controller: c, onDetails: (_) {})),
        );
        await t.pump();
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(find.byType(SpoonFeedImagePlaceholder), findsNWidgets(count));
        final pics = find.byType(SpoonFeedImage);
        expect(t.getSize(pics.first), t.getSize(pics.last));
        expect(find.text('✓ Better'), findsWidgets);
        final h = t
            .widget<SingleChildScrollView>(
              find.byKey(const ValueKey('comparison-horizontal')),
            )
            .controller!;
        expect(h.position.maxScrollExtent > 0, count == 3 && width < 568);
        if (h.position.maxScrollExtent > 0) {
          final before = t.getTopLeft(find.text('Ultra · Low Fat'));
          h.jumpTo(h.position.maxScrollExtent);
          await t.pump();
          expect(
            t.getTopLeft(find.text('Ultra · Low Fat')).dx,
            lessThan(before.dx),
          );
          expect(find.text('Not available'), findsWidgets);
        }
        final v = t
            .widget<ListView>(find.byKey(const ValueKey('comparison-vertical')))
            .controller!;
        final brand = find.text('Ultra · Low Fat');
        expect(
          t.getTopLeft(brand).dy,
          greaterThanOrEqualTo(
            t.getBottomLeft(find.text(fixtureProducts.first.name)).dy,
          ),
        );
        expect(
          t.getBottomLeft(brand).dy,
          lessThanOrEqualTo(t.getTopLeft(find.text('Details').first).dy),
        );
        expect(find.textContaining(RegExp(r'^PRODUCT [123]$')), findsNothing);
        expect(t.widget<Text>(find.text('Scores')).textAlign, TextAlign.start);
        v.jumpTo(v.position.maxScrollExtent);
        await t.pump();
        expect(find.text('Allergens'), findsOneWidget);
        v.jumpTo(0);
        h.jumpTo(0);
        await t.pump();
      }
    }
  });
  testWidgets(
    'Save form validates name, edit persists locally and delete asks first',
    (t) async {
      final c = lineup(2);
      await t.pumpWidget(host(ComparisonPage(controller: c)));
      await t.pump();
      await t.tap(find.byTooltip('Save comparison'));
      await t.pumpAndSettle();
      final submit = find.widgetWithText(FilledButton, 'Save');
      await t.tap(submit);
      await t.pump();
      expect(find.text('Enter a comparison name.'), findsOneWidget);
      await t.enterText(find.byType(TextField).first, 'Breakfast');
      await t.pumpAndSettle();
      await t.enterText(
        find.descendant(
          of: find.widgetWithText(SpoonFeedField, 'Notes (optional)'),
          matching: find.byType(TextField),
        ),
        'Note',
      );
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(find.byTooltip('Saved comparison'), findsOneWidget);
      expect(
        find.widgetWithText(SnackBar, 'Comparison saved.'),
        findsOneWidget,
      );
      expect(c.saved.single.name, 'Breakfast');
      await t.pumpWidget(const SizedBox());
      await t.pump();
      await t.pumpWidget(host(SavedComparisonsPage(controller: c)));
      await t.pump();
      await t.pumpAndSettle();
      await t.tap(find.text('Breakfast'));
      await t.pumpAndSettle();
      expect(find.text('Note'), findsOneWidget);
      final editButton = find.widgetWithText(OutlinedButton, 'Edit details');
      final content = find.byType(ComparisonTable);
      expect(t.getTopLeft(editButton).dx, t.getTopLeft(content).dx);
      expect(t.getSize(editButton).width, t.getSize(content).width);
      await t.tap(editButton);
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        t.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Breakfast',
      );
      expect(
        t.widget<TextField>(find.byType(TextField).last).controller!.text,
        'Note',
      );
      await t.enterText(find.byType(TextField).first, 'Updated');
      await t.tap(find.text('Save changes'));
      await t.pumpAndSettle();
      await t.tap(find.text('Back'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Delete Updated'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(c.saved.length, 1);
      await t.tap(find.byTooltip('Delete Updated'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Delete comparison'));
      await t.pumpAndSettle();
      expect(find.text('No saved comparisons yet.'), findsOneWidget);
    },
  );
  testWidgets(
    'Active actions delegate to the host; removal requires confirmation',
    (t) async {
      final c = lineup(2);
      String? requested;
      await t.pumpWidget(
        host(
          ComparisonPage(
            controller: c,
            onDetails: (p) => requested = p.id,
            onAddProduct: () => requested = 'add',
            onRequestAuthentication: () => requested = 'login',
            onBack: () => requested = 'back',
          ),
          member: false,
        ),
      );
      await t.pump();
      await t.tap(find.text('Details').first);
      expect(requested, 'ultra');
      await t.tap(find.text('Add product'));
      expect(requested, 'add');
      c.add(fixtureProducts[2]);
      await t.pumpAndSettle();
      expect(find.text('Discover'), findsNothing);
      expect(find.text('Add product'), findsNothing);
      c.remove(fixtureProducts[2].id);
      await t.pumpAndSettle();
      expect(find.text('Add product'), findsOneWidget);
      await t.tap(find.byTooltip('Save comparison'));
      await t.pumpAndSettle();
      await t.tap(find.text('Log in'));
      await t.pumpAndSettle();
      expect(requested, 'login');
      expect(c.saved, isEmpty);
      await t.tap(find.byTooltip('Remove Ultra Milk Low Fat'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(c.selected.length, 2);
      await t.tap(find.byTooltip('Remove Ultra Milk Low Fat'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Remove product'));
      await t.pumpAndSettle();
      expect(
        find.widgetWithText(SnackBar, 'Product removed from comparison.'),
        findsOneWidget,
      );
      expect(c.selected.single.id, 'diamond');
      expect(find.text('Add product'), findsOneWidget);
      await t.tap(find.text('Back'));
      expect(requested, 'back');
    },
  );
  testWidgets('Loading and error views expose progress and retry', (t) async {
    final c = lineup(0);
    var retry = false;
    await t.pumpWidget(
      host(SavedComparisonsPage(controller: c, state: SavedViewState.loading)),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await t.pumpWidget(
      host(
        SavedComparisonsPage(
          controller: c,
          state: SavedViewState.error,
          onRetry: () => retry = true,
        ),
      ),
    );
    await t.pump();
    await t.tap(find.text('Try again'));
    expect(retry, isTrue);
  });
}
