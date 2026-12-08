import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/config/api_config.dart';
import '../models/product.dart';
import '../models/product_detail.dart';
import '../models/product_filters.dart';

enum ProductFailure { loginRequired, notFound, rateLimited, unavailable }

/// Outcome of an API call: either [data] or a [failure] with a message to show.
class ProductResult<T> {
  const ProductResult.ok(this.data, [this.message])
    : failure = null;
  const ProductResult.fail(this.failure, this.message) : data = null;

  final T? data;
  final ProductFailure? failure;
  final String? message;

  bool get success => failure == null;
}

/// Talks to the Django product endpoints (`/api/products/...`).
class ProductService {
  ProductService(this.request);

  final CookieRequest request;

  static const _unavailableMessage =
      'Product data could not be loaded. Try again.';

  Uri _uri(String path, [Map<String, List<String>>? query]) {
    final base = Uri.parse(ApiConfig.baseUrl);
    return base.replace(
      path: '/api/products/$path',
      queryParameters: (query == null || query.isEmpty) ? null : query,
    );
  }

  // DRF answers every error with {"detail": "..."}. CookieRequest hides the
  // HTTP status, so the failure kind is read from that message instead.
  ProductResult<T>? _asFailure<T>(Object? body) {
    if (body is! Map || !body.containsKey('detail')) return null;
    final detail = body['detail'].toString();
    final lower = detail.toLowerCase();
    if (lower.contains('credentials') || lower.contains('authentication')) {
      return const ProductResult.fail(
        ProductFailure.loginRequired,
        'Log in to continue.',
      );
    }
    if (lower.contains('not found')) {
      return ProductResult.fail(ProductFailure.notFound, detail);
    }
    if (lower.contains('throttled')) {
      return const ProductResult.fail(
        ProductFailure.rateLimited,
        'Too many requests. Wait a moment and try again.',
      );
    }
    return ProductResult.fail(ProductFailure.unavailable, detail);
  }

  /// Search by name, or browse popular products when [query] is empty.
  Future<ProductResult<ProductListResponse>> fetchProducts(
    String query,
    ProductFilters filters,
  ) async {
    try {
      final grouped = <String, List<String>>{};
      for (final pair in filters.toQuery(query)) {
        grouped.putIfAbsent(pair.key, () => []).add(pair.value);
      }
      final body = await request.get(_uri('', grouped).toString());
      final failure = _asFailure<ProductListResponse>(body);
      if (failure != null) return failure;
      if (body is Map<String, dynamic> && body['results'] is List) {
        return ProductResult.ok(ProductListResponse.fromJson(body));
      }
      return const ProductResult.fail(
        ProductFailure.unavailable,
        _unavailableMessage,
      );
    } catch (_) {
      return const ProductResult.fail(
        ProductFailure.unavailable,
        _unavailableMessage,
      );
    }
  }

  Future<ProductResult<ProductDetail>> fetchDetail(String barcode) async {
    try {
      final body = await request.get(_uri('$barcode/').toString());
      final failure = _asFailure<ProductDetail>(body);
      if (failure != null) return failure;
      if (body is Map<String, dynamic> && body['barcode'] != null) {
        return ProductResult.ok(ProductDetail.fromJson(body));
      }
      return const ProductResult.fail(
        ProductFailure.unavailable,
        _unavailableMessage,
      );
    } catch (_) {
      return const ProductResult.fail(
        ProductFailure.unavailable,
        _unavailableMessage,
      );
    }
  }

  /// Saves or removes a favorite. Returns the new saved state.
  Future<ProductResult<bool>> toggleFavorite(Product product) async {
    // Guests are told to log in without spending a request.
    if (!request.loggedIn) {
      return const ProductResult.fail(
        ProductFailure.loginRequired,
        'Log in to save products.',
      );
    }
    try {
      final body = await request.post(_uri('${product.barcode}/favorite/').toString(), {
        'product_name': product.name,
      });
      final failure = _asFailure<bool>(body);
      if (failure != null) return failure;
      if (body is Map && body['saved'] is bool) {
        return ProductResult.ok(
          body['saved'] as bool,
          body['message']?.toString(),
        );
      }
      return const ProductResult.fail(
        ProductFailure.unavailable,
        'Could not update your saved products.',
      );
    } catch (_) {
      return const ProductResult.fail(
        ProductFailure.unavailable,
        'Could not update your saved products.',
      );
    }
  }
}
