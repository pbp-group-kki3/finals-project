import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../models/product_detail.dart';
import '../models/product_filters.dart';
import '../services/product_service.dart';

enum DiscoverStatus { loading, success, empty, error }

enum CompareOutcome { added, removed, limitReached }

/// State behind the Discover tab: search, filters, results, favorites and
/// the products picked for comparison.
class DiscoverProvider extends ChangeNotifier {
  DiscoverProvider(this._service);

  final ProductService _service;

  // The comparison screen shows two or three products side by side.
  static const maxCompare = 3;

  DiscoverStatus status = DiscoverStatus.loading;
  String query = '';
  ProductFilters filters = const ProductFilters();
  List<Product> products = const [];
  String? errorMessage;
  bool stale = false;

  final List<Product> _compare = [];
  List<Product> get compareSelection => List.unmodifiable(_compare);

  // Last good answer per request, so a dropped connection still shows
  // something the user has already seen.
  final Map<String, ProductListResponse> _cache = {};

  // Only the newest request may update the screen; older answers are ignored.
  int _requestId = 0;

  bool get isLoggedIn => _service.request.loggedIn;

  bool get hasActiveSearch => query.isNotEmpty || !filters.isDefault;

  Future<void> load() => _fetch();

  Future<void> search(String text) {
    query = text.trim();
    return _fetch();
  }

  Future<void> applyFilters(ProductFilters next) {
    filters = next;
    return _fetch();
  }

  Future<void> clearFilters() {
    filters = const ProductFilters();
    return _fetch();
  }

  /// Back to the popular products list.
  Future<void> reset() {
    query = '';
    filters = const ProductFilters();
    return _fetch();
  }

  Future<void> retry() => _fetch(useCache: false);

  Future<ProductResult<ProductDetail>> fetchDetail(String barcode) =>
      _service.fetchDetail(barcode);

  // Quick chips under the search field toggle one filter each.
  bool get halalOn => filters.labels.contains('halal');
  bool get gradeABOn =>
      filters.grades.length == 2 &&
      filters.grades.containsAll(const {'A', 'B'});
  bool get notUltraOn => filters.processing == ProcessingFilter.notUltra;

  Future<void> toggleHalal() {
    final labels = {...filters.labels};
    halalOn ? labels.remove('halal') : labels.add('halal');
    return applyFilters(filters.copyWith(labels: labels));
  }

  Future<void> toggleGradeAB() => applyFilters(
    filters.copyWith(grades: gradeABOn ? <String>{} : <String>{'A', 'B'}),
  );

  Future<void> toggleNotUltra() => applyFilters(
    filters.copyWith(
      processing: notUltraOn ? ProcessingFilter.any : ProcessingFilter.notUltra,
    ),
  );

  Future<void> _fetch({bool useCache = true}) async {
    final id = ++_requestId;
    status = DiscoverStatus.loading;
    errorMessage = null;
    notifyListeners();

    final key = _cacheKey();
    final result = await _service.fetchProducts(query, filters);
    if (id != _requestId) return;

    if (result.success) {
      final data = result.data!;
      _cache[key] = data;
      _show(data.products, stale: data.stale);
      return;
    }

    // The request failed: fall back to what was loaded before, if anything.
    final cached = useCache ? _cache[key] : null;
    if (cached != null) {
      _show(cached.products, stale: true);
      return;
    }
    products = const [];
    stale = false;
    errorMessage = result.message;
    status = DiscoverStatus.error;
    notifyListeners();
  }

  void _show(List<Product> list, {required bool stale}) {
    products = list;
    this.stale = stale;
    status = list.isEmpty ? DiscoverStatus.empty : DiscoverStatus.success;
    notifyListeners();
  }

  String _cacheKey() => filters
      .toQuery(query)
      .map((pair) => '${pair.key}=${pair.value}')
      .join('&');

  /// Flips the heart right away and undoes it if the server refuses.
  Future<ProductResult<bool>> toggleFavorite(Product product) async {
    if (!isLoggedIn) {
      return const ProductResult.fail(
        ProductFailure.loginRequired,
        'Log in to save products.',
      );
    }
    final wasSaved = _isSaved(product.barcode, product.isFavorite);
    syncFavorite(product.barcode, !wasSaved);

    final result = await _service.toggleFavorite(product);
    if (result.success) {
      syncFavorite(product.barcode, result.data!);
    } else {
      syncFavorite(product.barcode, wasSaved);
    }
    return result;
  }

  bool _isSaved(String barcode, bool fallback) {
    final match = products.where((p) => p.barcode == barcode);
    return match.isEmpty ? fallback : match.first.isFavorite;
  }

  /// Keeps the list in step when a heart changes elsewhere (detail page).
  void syncFavorite(String barcode, bool saved) {
    products = [
      for (final p in products)
        p.barcode == barcode ? p.copyWith(isFavorite: saved) : p,
    ];
    for (final entry in _cache.entries.toList()) {
      _cache[entry.key] = ProductListResponse(
        query: entry.value.query,
        stale: entry.value.stale,
        products: [
          for (final p in entry.value.products)
            p.barcode == barcode ? p.copyWith(isFavorite: saved) : p,
        ],
      );
    }
    notifyListeners();
  }

  bool isInCompare(String barcode) => _compare.any((p) => p.barcode == barcode);

  CompareOutcome toggleCompare(Product product) {
    if (isInCompare(product.barcode)) {
      _compare.removeWhere((p) => p.barcode == product.barcode);
      notifyListeners();
      return CompareOutcome.removed;
    }
    if (_compare.length >= maxCompare) return CompareOutcome.limitReached;
    _compare.add(product);
    notifyListeners();
    return CompareOutcome.added;
  }
}
