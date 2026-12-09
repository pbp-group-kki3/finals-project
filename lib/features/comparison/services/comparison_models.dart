import 'package:flutter/painting.dart';

class ComparisonProduct {
  const ComparisonProduct(
    this.id,
    this.name,
    this.shortName,
    this.columnLabel, {
    this.image,
    this.grade,
  });
  final String id, name, shortName, columnLabel;
  final ImageProvider? image;
  final String? grade;
}

class ComparisonMetric {
  const ComparisonMetric(
    this.label,
    this.values, {
    this.betterAlongside = const {},
    this.better = const {},
  });
  final String label;
  final Map<String, String> values;

  /// A predefined display flag for a product alongside the listed counterpart.
  final Map<String, Set<String>> betterAlongside;
  final Set<String> better;
  bool isBetter(String id, Iterable<String> lineup) =>
      better.contains(id) ||
      lineup.any(betterAlongside[id]?.contains ?? (_) => false);
}

class ComparisonSection {
  const ComparisonSection(this.title, this.metrics);
  final String title;
  final List<ComparisonMetric> metrics;
}

/// Stores lineup metadata and product identities. Reopening fetches the latest metrics.
class SavedComparison {
  SavedComparison(
    this.id,
    this.name,
    this.notes,
    Iterable<ComparisonProduct> products, {
    this.createdAt,
  }) : products = List.unmodifiable(products);
  factory SavedComparison.fromJson(Map<String, dynamic> json) {
    final ids = List<String>.from(json['barcodes'] as List);
    return SavedComparison(
      json['id'] as int,
      json['name'] as String,
      json['notes'] as String,
      ids.map((id) => ComparisonProduct(id, id, id, id)),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
  final DateTime? createdAt;
  final int id;
  final String name, notes;
  final List<ComparisonProduct> products;
}

class ComparisonResult {
  const ComparisonResult(this.products, this.sections, this.unavailable);
  final List<ComparisonProduct> products;
  final List<ComparisonSection> sections;
  final List<String> unavailable;

  /// Pairs each metric cell with its product barcode in the response order.
  factory ComparisonResult.fromJson(
    Map<String, dynamic> json, {
    required List<String> requested,
  }) {
    final products = <ComparisonProduct>[];
    for (final product in json['products'] as List) {
      final id = product['barcode'] as String;
      final name = product['name'] as String;
      final brand = product['brand'] as String;
      final url = product['image_url'] as String?;
      products.add(
        ComparisonProduct(
          id,
          name,
          name,
          brand.isEmpty ? name : brand,
          image: url == null || url.isEmpty ? null : NetworkImage(url),
        ),
      );
    }
    final unavailable = List<String>.from(json['unavailable_barcodes'] as List);
    final received = [...products.map((p) => p.id), ...unavailable];
    if (received.length != requested.length ||
        received.toSet().length != received.length ||
        !received.toSet().containsAll(requested)) {
      throw const FormatException(
        'The response does not match the requested lineup.',
      );
    }
    final sections = <ComparisonSection>[];
    for (final section in json['sections'] as List) {
      final metrics = <ComparisonMetric>[];
      for (final row in section['rows'] as List) {
        final cells = row['cells'] as List;
        if (cells.length != products.length) {
          throw const FormatException('Product and metric columns differ.');
        }
        final values = <String, String>{};
        final better = <String>{};
        for (final (i, product) in products.indexed) {
          values[product.id] = cells[i]['display'] as String;
          if (cells[i]['is_better'] as bool) better.add(product.id);
        }
        metrics.add(
          ComparisonMetric(row['label'] as String, values, better: better),
        );
      }
      sections.add(ComparisonSection(section['title'] as String, metrics));
    }
    return ComparisonResult(products, sections, unavailable);
  }
}

class SavedComparisonDetail {
  const SavedComparisonDetail(this.record, this.result);
  final SavedComparison record;
  final ComparisonResult result;
}
