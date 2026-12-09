import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:spoonfed_mobile/features/main/models/product.dart';
import 'package:spoonfed_mobile/features/main/models/product_detail.dart';
import 'package:spoonfed_mobile/features/main/models/product_filters.dart';
import 'package:spoonfed_mobile/features/main/providers/discover_provider.dart';
import 'package:spoonfed_mobile/features/main/screens/discover_page.dart';
import 'package:spoonfed_mobile/features/main/services/product_service.dart';
import 'package:spoonfed_mobile/features/main/widgets/filters_dialog.dart';

Map<String, dynamic> card(String code, String name, {String grade = 'B'}) => {
  'barcode': code,
  'name': name,
  'brand': 'Ultra Jaya',
  'quantity': '1 L',
  'image_url': '',
  'grade': grade,
  'score': 62.5,
  'nutri_score': 'B',
  'green_score': '?',
  'nova': '1',
  'tags': ['Halal'],
  'is_favorite': false,
  'preference_fit': null,
};

Map<String, dynamic> listBody(List<Map<String, dynamic>> items) => {
  'query': '',
  'stale': false,
  'count': items.length,
  'results': items,
};

Map<String, dynamic> detailBody() => {
  ...card('8998009010637', 'Ultra Milk Low Fat', grade: 'C'),
  'grade_breakdown': [
    {
      'label': 'Nutrition: Nutri-Score B (50% weight)',
      'points': 75,
      'tone': 'success',
    },
    {
      'label': 'Environment: Green-Score 37 (35% weight)',
      'points': 37,
      'tone': 'danger',
    },
    {'label': 'Processing: NOVA ? (not counted)', 'points': null, 'tone': ''},
  ],
  'nutrition': [
    {'label': 'Energy', 'value': '44 kcal', 'good': false},
    {'label': 'Salt', 'value': '0.125 g', 'good': true},
  ],
  'nutrition_unit': '100 ml',
  'ingredients': 'Fresh Milk,\nSalt',
  'alternatives': [card('8993351121307', 'Diamond Susu UHT')],
};

/// Stands in for the real CookieRequest so no network is touched.
class FakeRequest extends CookieRequest {
  FakeRequest({this.onGet, this.onPost, this.dailyFeed = const {'error': 'offline'}});

  final Map<String, dynamic> dailyFeed;

  Future<dynamic> Function(String url)? onGet;
  Future<dynamic> Function(String url, dynamic data)? onPost;
  final List<String> urls = [];

  @override
  Future<dynamic> get(String url) async {
    // The Food of the Day banner asks for its own endpoint; it is not a product call.
    if (url.contains('/api/food-of-the-day/')) return dailyFeed;
    urls.add(url);
    return onGet!(url);
  }

  @override
  Future<dynamic> post(String url, dynamic data) async => onPost!(url, data);
}

void main() {
  group('Models', () {
    test('Product.fromJson survives missing fields', () {
      final product = Product.fromJson({'barcode': '1', 'name': null});
      expect(product.displayName, 'Unnamed product');
      expect(product.grade, '?');
      expect(product.nova, '?');
      expect(product.tags, isEmpty);
      expect(product.preferenceFit, isNull);
      expect(product.brandAndQuantity, '');
    });

    test('Product.fromJson reads the preference fit chip', () {
      final product = Product.fromJson({
        ...card('1', 'A'),
        'preference_fit': {'status': 'conflict', 'text': 'Contains milk'},
      });
      expect(product.preferenceFit!.status, FitStatus.conflict);
      expect(product.brandAndQuantity, 'Ultra Jaya, 1 L');
    });

    test('ProductDetail.fromJson parses panels and alternatives', () {
      final detail = ProductDetail.fromJson(detailBody());
      expect(detail.gradeBreakdown, hasLength(3));
      expect(detail.gradeBreakdown.last.points, isNull);
      expect(detail.nutrition.last.good, isTrue);
      expect(detail.nutritionUnit, '100 ml');
      expect(detail.alternatives.single.name, 'Diamond Susu UHT');
    });

    test('ProductFilters builds the query and counts active filters', () {
      const filters = ProductFilters(
        grades: {'A', 'B'},
        labels: {'halal'},
        processing: ProcessingFilter.notUltra,
        sort: ProductSort.grade,
      );
      // Sort is not counted as a filter.
      expect(filters.activeCount, 4);
      final query = filters.toQuery('milk').map((e) => '${e.key}=${e.value}');
      expect(
        query,
        containsAll([
          'q=milk',
          'grade=A',
          'grade=B',
          'label=halal',
          'processing=not_ultra',
          'sort=grade',
        ]),
      );
      expect(const ProductFilters().isDefault, isTrue);
      expect(const ProductFilters().toQuery(''), isEmpty);
    });
  });

  group('ProductService', () {
    test('sends repeated filter keys and parses results', () async {
      final request = FakeRequest(
        onGet: (_) async => listBody([card('1', 'Susu')]),
      );
      final result = await ProductService(request).fetchProducts(
        'susu',
        const ProductFilters(grades: {'A', 'B'}),
      );
      expect(result.success, isTrue);
      expect(result.data!.products.single.name, 'Susu');
      final url = Uri.parse(request.urls.single);
      expect(url.path, '/api/products/');
      expect(url.queryParametersAll['grade'], ['A', 'B']);
      expect(url.queryParameters['q'], 'susu');
    });

    test('maps DRF error messages to failure kinds', () async {
      Future<ProductFailure?> failureFor(Object body) async {
        final service = ProductService(FakeRequest(onGet: (_) async => body));
        return (await service.fetchDetail('123')).failure;
      }

      expect(
        await failureFor({'detail': 'Product not found.'}),
        ProductFailure.notFound,
      );
      expect(
        await failureFor({'detail': 'Request was throttled.'}),
        ProductFailure.rateLimited,
      );
      expect(
        await failureFor({
          'detail': 'Authentication credentials were not provided.',
        }),
        ProductFailure.loginRequired,
      );
      expect(
        await failureFor({'detail': 'Open Food Facts is down'}),
        ProductFailure.unavailable,
      );
    });

    test('network errors become a friendly failure, not a crash', () async {
      final service = ProductService(
        FakeRequest(onGet: (_) async => throw Exception('socket')),
      );
      final result = await service.fetchProducts('', const ProductFilters());
      expect(result.failure, ProductFailure.unavailable);
      expect(result.message, contains('could not be loaded'));
    });

    test('favorite requires a session and posts the product name', () async {
      final request = FakeRequest(
        onPost: (url, data) async {
          expect(url, endsWith('/api/products/42/favorite/'));
          expect(data, {'product_name': 'Susu'});
          return {'saved': true, 'message': 'Saved'};
        },
      );
      final service = ProductService(request);
      final product = Product.fromJson(card('42', 'Susu'));

      final guest = await service.toggleFavorite(product);
      expect(guest.failure, ProductFailure.loginRequired);

      request.loggedIn = true;
      final member = await service.toggleFavorite(product);
      expect(member.data, isTrue);
    });
  });

  group('DiscoverProvider', () {
    DiscoverProvider build(FakeRequest request) =>
        DiscoverProvider(ProductService(request));

    test('load moves from loading to success', () async {
      final provider = build(
        FakeRequest(onGet: (_) async => listBody([card('1', 'A')])),
      );
      final future = provider.load();
      expect(provider.status, DiscoverStatus.loading);
      await future;
      expect(provider.status, DiscoverStatus.success);
      expect(provider.products, hasLength(1));
    });

    test('empty and error states', () async {
      final request = FakeRequest(onGet: (_) async => listBody([]));
      final provider = build(request);
      await provider.search('zzz');
      expect(provider.status, DiscoverStatus.empty);

      request.onGet = (_) async => throw Exception('down');
      await provider.search('milk');
      expect(provider.status, DiscoverStatus.error);
      expect(provider.errorMessage, isNotNull);
    });

    test('falls back to the last good answer when the request fails', () async {
      final request = FakeRequest(
        onGet: (_) async => listBody([card('1', 'A')]),
      );
      final provider = build(request);
      await provider.search('milk');

      request.onGet = (_) async => throw Exception('offline');
      await provider.search('milk');
      expect(provider.status, DiscoverStatus.success);
      expect(provider.stale, isTrue);

      // Retry skips the cache so a real failure is shown.
      await provider.retry();
      expect(provider.status, DiscoverStatus.error);
    });

    test('quick filters toggle and keep the other filters', () async {
      final provider = build(
        FakeRequest(onGet: (_) async => listBody([card('1', 'A')])),
      );
      await provider.toggleHalal();
      await provider.toggleGradeAB();
      await provider.toggleNotUltra();
      expect(provider.halalOn && provider.gradeABOn && provider.notUltraOn, true);
      expect(provider.filters.activeCount, 4);
      await provider.toggleHalal();
      expect(provider.halalOn, isFalse);
      expect(provider.gradeABOn, isTrue);
    });

    test('favorite flips right away and rolls back on failure', () async {
      final request = FakeRequest(
        onGet: (_) async => listBody([card('1', 'A')]),
        onPost: (url, data) async => {'detail': 'Throttled, slow down'},
      )..loggedIn = true;
      final provider = build(request);
      await provider.load();

      final pending = provider.toggleFavorite(provider.products.first);
      expect(provider.products.first.isFavorite, isTrue);
      final result = await pending;
      expect(result.success, isFalse);
      expect(provider.products.first.isFavorite, isFalse);
    });

    test('compare keeps at most three products', () async {
      final provider = build(FakeRequest(onGet: (_) async => listBody([])));
      Product p(int i) => Product.fromJson(card('$i', 'P$i'));
      expect(provider.toggleCompare(p(1)), CompareOutcome.added);
      expect(provider.toggleCompare(p(2)), CompareOutcome.added);
      expect(provider.toggleCompare(p(3)), CompareOutcome.added);
      expect(provider.toggleCompare(p(4)), CompareOutcome.limitReached);
      expect(provider.toggleCompare(p(2)), CompareOutcome.removed);
      expect(provider.compareSelection, hasLength(2));
    });
  });

  group('Screens', () {
    Future<void> pump(
      WidgetTester tester,
      FakeRequest request, {
      Size size = const Size(390, 844),
      Widget? home,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        Provider<CookieRequest>.value(
          value: request,
          child: MaterialApp(
            home: Scaffold(body: home ?? const DiscoverPage()),
          ),
        ),
      );
    }

    testWidgets('shows today’s recipe above search even with no products', (
      tester,
    ) async {
      final request = FakeRequest(
        onGet: (_) async => listBody([]),
        dailyFeed: {
          'today': {
            'recipe': {'title': 'Bean soup'},
          },
        },
      );
      await pump(tester, request);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Bean soup')).dy,
        lessThan(tester.getTopLeft(find.text('Discover products')).dy),
      );
    });

    testWidgets('shows the loading skeleton, then product cards', (
      tester,
    ) async {
      final request = FakeRequest(
        onGet: (_) async => listBody([card('1', 'Ultra Milk Full Cream')]),
      );
      await pump(tester, request);
      expect(find.text('SEARCHING'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Ultra Milk Full Cream'), findsOneWidget);
      expect(find.text('matching product'), findsOneWidget);
      expect(find.text('Halal'), findsNWidgets(2)); // quick chip + card tag
      expect(find.byTooltip('Filters and sort'), findsOneWidget);
    });

    testWidgets('daily recipe appears above Discovery even with no product results', (tester) async {
      final request = FakeRequest(
        onGet: (_) async => listBody([]),
        dailyFeed: {
          'today': {'recipe': {'title': 'Today’s lentil soup'}},
          'past_meals': [],
        },
      );
      await pump(tester, request);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Today’s lentil soup')).dy,
          lessThan(tester.getTopLeft(find.text('Discover products')).dy));
    });

    testWidgets('shows the no-results state and clears filters', (
      tester,
    ) async {
      final request = FakeRequest(onGet: (_) async => listBody([]));
      await pump(tester, request);
      await tester.pumpAndSettle();
      expect(find.text('No products found'), findsOneWidget);
      expect(find.text('Food of the Day'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(request.urls.length, 2);
    });

    testWidgets('shows load failed and retries', (tester) async {
      var fail = true;
      final request = FakeRequest(
        onGet: (_) async =>
            fail ? throw Exception('down') : listBody([card('1', 'Susu')]),
      );
      await pump(tester, request);
      await tester.pumpAndSettle();
      expect(find.text('Products unavailable'), findsOneWidget);
      // The Discover header and search stay on screen around the message.
      expect(find.text('Discover products'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Halal'), findsOneWidget);
      fail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Susu'), findsOneWidget);
    });

    testWidgets('search runs on submit and the filter badge updates', (
      tester,
    ) async {
      final request = FakeRequest(
        onGet: (_) async => listBody([card('1', 'Susu')]),
      );
      await pump(tester, request);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'susu uht');
      // Typing alone must not call the API.
      expect(request.urls.length, 1);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(request.urls.length, 2);
      expect(Uri.parse(request.urls.last).queryParameters['q'], 'susu uht');
      expect(find.text('matching product'), findsOneWidget);

      // A quick filter sends its choice with the same search.
      await tester.tap(find.text('Not ultra-processed'));
      await tester.pumpAndSettle();
      final last = Uri.parse(request.urls.last).queryParameters;
      expect(last['processing'], 'not_ultra');
      expect(last['q'], 'susu uht');
    });

    testWidgets('guests get a login prompt for heart and compare', (
      tester,
    ) async {
      final request = FakeRequest(
        onGet: (_) async => listBody([card('1', 'Susu')]),
      );
      await pump(tester, request);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Save Susu'));
      await tester.pumpAndSettle();
      expect(find.text('Log in to continue'), findsOneWidget);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('+ Compare'));
      await tester.pumpAndSettle();
      expect(find.text('Log in to continue'), findsOneWidget);
    });

    testWidgets('members can select and remove a product without a snackbar', (
      tester,
    ) async {
      final request = FakeRequest(
        onGet: (_) async => listBody([card('1', 'Susu')]),
      )..loggedIn = true;
      await pump(tester, request);
      await tester.pumpAndSettle();

      await tester.tap(find.text('+ Compare'));
      await tester.pump();
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('1 of 3 selected'), findsOneWidget);
      expect(find.text('✓ Added'), findsOneWidget);

      await tester.tap(find.text('✓ Added'));
      await tester.pumpAndSettle();
      expect(find.text('+ Compare'), findsOneWidget);
      expect(find.text('1 of 3 selected'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    for (final size in [
      const Size(360, 740),
      const Size(390, 844),
      const Size(820, 1180),
    ]) {
      testWidgets('lays out without overflow at ${size.width.toInt()} wide', (
        tester,
      ) async {
        final request = FakeRequest(
          onGet: (_) async => listBody([
            card('1', 'A very long product name that has to be cut off'),
            card('2', 'Second', grade: '?'),
            card('3', 'Third', grade: 'E'),
          ]),
        );
        await pump(tester, request, size: size);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(ListView), findsOneWidget);
      });
    }

    Future<void> openFilters(
      WidgetTester tester,
      void Function(ProductFilters?) onResult,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  onResult(await showFiltersDialog(context, const ProductFilters())),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('filters dialog returns the draft only on Apply', (
      tester,
    ) async {
      ProductFilters? result;
      await openFilters(tester, (value) => result = value);
      expect(find.text('Filters & sort'), findsOneWidget);
      // Only the four allergens the backend filters on are offered.
      expect(find.text('Soy'), findsOneWidget);
      expect(find.text('Fish'), findsNothing);
      expect(find.text('No palm oil'), findsOneWidget);

      await tester.tap(find.text('A'));
      await tester.tap(find.text('Vegan'));
      await tester.tap(find.text('Best grade'));
      await tester.tap(find.text('Not ultra-processed'));
      await tester.tap(find.text('Soy'));
      await tester.tap(find.text('Apply filters'));
      await tester.pumpAndSettle();
      expect(result!.grades, {'A'});
      expect(result!.labels, {'vegan'});
      expect(result!.sort, ProductSort.grade);
      expect(result!.processing, ProcessingFilter.notUltra);
      expect(result!.avoid, {'soy'});
    });

    testWidgets('filters dialog Clear resets the draft, close keeps results', (
      tester,
    ) async {
      ProductFilters? result = const ProductFilters(grades: {'B'});
      await openFilters(tester, (value) => result = value);
      await tester.tap(find.text('A'));
      await tester.tap(find.text('Clear filters'));
      await tester.tap(find.text('Apply filters'));
      await tester.pumpAndSettle();
      expect(result!.isDefault, isTrue);

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close filters'));
      await tester.pumpAndSettle();
      // Dismissing returns null, so the page keeps its current filters.
      expect(result, isNull);
    });

    testWidgets('Details opens the full product page', (tester) async {
      final request = FakeRequest(
        onGet: (url) async => url.contains('/api/products/1/')
            ? detailBody()
            : listBody([card('1', 'Susu')]),
      );
      await pump(tester, request);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      expect(find.text('Ultra Milk Low Fat'), findsWidgets);
      expect(find.text('Discover'), findsOneWidget); // breadcrumb
      expect(find.text('How the grade is built'), findsOneWidget);
      expect(find.text('Nutrition (Nutri-Score B)'), findsOneWidget);
      expect(find.text('Not counted'), findsOneWidget);
      expect(find.text('Nutrition per 100 ml'), findsOneWidget);
      expect(find.text('Fresh Milk, Salt'), findsOneWidget);
      expect(find.text('Carbon footprint'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Diamond Susu UHT'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Recommendations'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // The breadcrumb goes back to the list.
      await tester.scrollUntilVisible(
        find.text('Discover'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Discover'));
      await tester.pumpAndSettle();
      expect(find.text('Discover products'), findsOneWidget);
    });

    testWidgets('product page shows not found', (tester) async {
      final request = FakeRequest(
        onGet: (url) async => url.contains('/api/products/1/')
            ? {'detail': 'Product not found.'}
            : listBody([card('1', 'Susu')]),
      );
      await pump(tester, request);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      expect(find.text('Product not found'), findsOneWidget);
    });
  });
}
