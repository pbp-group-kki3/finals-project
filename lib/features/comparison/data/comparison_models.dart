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
  });
  final String label;
  final Map<String, String> values;

  /// A predefined display flag for a product alongside the listed counterpart.
  final Map<String, Set<String>> betterAlongside;
  bool isBetter(String id, Iterable<String> lineup) =>
      lineup.any(betterAlongside[id]?.contains ?? (_) => false);
}

class ComparisonSection {
  const ComparisonSection(this.title, this.metrics);
  final String title;
  final List<ComparisonMetric> metrics;
}

class SavedComparison {
  SavedComparison(
    this.id,
    this.name,
    this.notes,
    Iterable<ComparisonProduct> products,
  ) : products = List.unmodifiable(products);
  final int id;
  final String name, notes;
  final List<ComparisonProduct> products;
}
