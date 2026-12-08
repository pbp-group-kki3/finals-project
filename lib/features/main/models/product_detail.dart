import 'product.dart';

class GradeBreakdownRow {
  const GradeBreakdownRow({
    required this.label,
    required this.points,
    required this.tone,
  });

  final String label;

  // Null when this part is not counted (for example a missing NOVA group).
  final int? points;

  // "success", "warning" or "danger", picked by the backend from the points.
  final String tone;

  factory GradeBreakdownRow.fromJson(Map<String, dynamic> json) =>
      GradeBreakdownRow(
        label: (json['label'] ?? '').toString(),
        points: (json['points'] as num?)?.round(),
        tone: (json['tone'] ?? '').toString(),
      );
}

class NutritionRow {
  const NutritionRow({
    required this.label,
    required this.value,
    required this.good,
  });

  final String label;
  final String value;
  final bool good;

  factory NutritionRow.fromJson(Map<String, dynamic> json) => NutritionRow(
    label: (json['label'] ?? '').toString(),
    value: (json['value'] ?? '?').toString(),
    good: json['good'] == true,
  );
}

/// A product from `GET /api/products/<barcode>/` with its detail panels.
class ProductDetail {
  const ProductDetail({
    required this.product,
    required this.gradeBreakdown,
    required this.nutrition,
    required this.nutritionUnit,
    required this.ingredients,
    required this.alternatives,
  });

  final Product product;
  final List<GradeBreakdownRow> gradeBreakdown;
  final List<NutritionRow> nutrition;
  final String nutritionUnit;
  final String? ingredients;
  final List<Product> alternatives;

  factory ProductDetail.fromJson(Map<String, dynamic> json) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) parse) {
      final raw = json[key];
      if (raw is! List) return const [];
      return raw.whereType<Map<String, dynamic>>().map(parse).toList();
    }

    final ingredients = json['ingredients']?.toString().trim();
    return ProductDetail(
      product: Product.fromJson(json),
      gradeBreakdown: list('grade_breakdown', GradeBreakdownRow.fromJson),
      nutrition: list('nutrition', NutritionRow.fromJson),
      nutritionUnit: (json['nutrition_unit'] ?? '100 g or ml').toString(),
      ingredients: (ingredients == null || ingredients.isEmpty)
          ? null
          : ingredients,
      alternatives: list('alternatives', Product.fromJson),
    );
  }

  ProductDetail copyWith({Product? product}) => ProductDetail(
    product: product ?? this.product,
    gradeBreakdown: gradeBreakdown,
    nutrition: nutrition,
    nutritionUnit: nutritionUnit,
    ingredients: ingredients,
    alternatives: alternatives,
  );
}
