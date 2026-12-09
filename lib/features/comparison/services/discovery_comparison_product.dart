import 'package:flutter/painting.dart';

import '../../main/models/product.dart';
import 'comparison_models.dart';

/// Keeps the Discovery summary available to the existing detail-route callback,
/// including after a search removes this product from the visible results.
class DiscoveryComparisonProduct extends ComparisonProduct {
  DiscoveryComparisonProduct._(this.source)
    : super(
        source.barcode,
        source.displayName,
        source.displayName,
        source.brandAndQuantity.isEmpty
            ? source.displayName
            : source.brandAndQuantity,
        grade: source.grade == '?' || source.grade.isEmpty
            ? null
            : source.grade,
        image: source.imageUrl.isEmpty ? null : NetworkImage(source.imageUrl),
      );

  /// The original Discovery product supplies details such as quantity and favorite status.
  final Product source;

  /// Products without an identity cannot safely participate in selection.
  static DiscoveryComparisonProduct? fromProduct(Product product) =>
      product.barcode.trim().isEmpty
      ? null
      : DiscoveryComparisonProduct._(product);
}
