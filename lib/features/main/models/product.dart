/// How a product matches the signed-in member's diet and allergies.
enum FitStatus { fits, unknown, conflict }

class PreferenceFit {
  const PreferenceFit({required this.status, required this.text});

  final FitStatus status;
  final String text;

  // Returns null when the backend sends nothing (signed out or no preferences).
  static PreferenceFit? fromJson(Object? json) {
    if (json is! Map) return null;
    final text = json['text']?.toString() ?? '';
    if (text.isEmpty) return null;
    final status = switch (json['status']) {
      'fits' => FitStatus.fits,
      'conflict' => FitStatus.conflict,
      _ => FitStatus.unknown,
    };
    return PreferenceFit(status: status, text: text);
  }
}

/// One product as returned by `GET /api/products/` (a card in the list).
class Product {
  const Product({
    required this.barcode,
    required this.name,
    required this.brand,
    required this.quantity,
    required this.imageUrl,
    required this.grade,
    required this.score,
    required this.nutriScore,
    required this.greenScore,
    required this.nova,
    required this.tags,
    required this.isFavorite,
    required this.preferenceFit,
  });

  final String barcode;
  final String name;
  final String brand;
  final String quantity;
  final String imageUrl;
  final String grade;
  final double? score;
  final String nutriScore;
  final String greenScore;
  final String nova;
  final List<String> tags;
  final bool isFavorite;
  final PreferenceFit? preferenceFit;

  factory Product.fromJson(Map<String, dynamic> json) {
    // Open Food Facts leaves many fields empty, so every key falls back to a safe value.
    String text(String key) => (json[key] ?? '').toString().trim();
    String tile(String key) {
      final value = text(key);
      return value.isEmpty ? '?' : value;
    }

    final rawTags = json['tags'];
    return Product(
      barcode: text('barcode'),
      name: text('name'),
      brand: text('brand'),
      quantity: text('quantity'),
      imageUrl: text('image_url'),
      grade: tile('grade'),
      score: (json['score'] as num?)?.toDouble(),
      nutriScore: tile('nutri_score'),
      greenScore: tile('green_score'),
      nova: tile('nova'),
      tags: rawTags is List
          ? rawTags.map((tag) => tag.toString()).toList()
          : const [],
      isFavorite: json['is_favorite'] == true,
      preferenceFit: PreferenceFit.fromJson(json['preference_fit']),
    );
  }

  Product copyWith({bool? isFavorite}) => Product(
    barcode: barcode,
    name: name,
    brand: brand,
    quantity: quantity,
    imageUrl: imageUrl,
    grade: grade,
    score: score,
    nutriScore: nutriScore,
    greenScore: greenScore,
    nova: nova,
    tags: tags,
    isFavorite: isFavorite ?? this.isFavorite,
    preferenceFit: preferenceFit,
  );

  /// "Ultra Jaya, 1 L" style line under the product name.
  String get brandAndQuantity =>
      [brand, quantity].where((part) => part.isNotEmpty).join(', ');

  String get displayName => name.isEmpty ? 'Unnamed product' : name;
}

/// Result of a search or browse request.
class ProductListResponse {
  const ProductListResponse({
    required this.query,
    required this.stale,
    required this.products,
  });

  final String query;

  // True when Open Food Facts was down and Django served an older saved copy.
  final bool stale;
  final List<Product> products;

  factory ProductListResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['results'];
    return ProductListResponse(
      query: (json['query'] ?? '').toString(),
      stale: json['stale'] == true,
      products: raw is List
          ? raw
                .whereType<Map<String, dynamic>>()
                .map(Product.fromJson)
                .toList()
          : const [],
    );
  }
}
