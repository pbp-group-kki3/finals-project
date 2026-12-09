import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../../main/models/product.dart';
import '../../main/models/product_detail.dart';
import '../../main/screens/product_detail_page.dart';
import '../../main/providers/discover_provider.dart';
import '../../main/widgets/login_prompt.dart';
import '../../main/widgets/product_actions.dart';
import 'package:provider/provider.dart';
import '../services/discovery_comparison_product.dart';
import '../services/comparison_models.dart';

/// Opens Discovery’s detail layout with the values already loaded for this comparison.
Future<void> showComparisonProductDetails(
  BuildContext context,
  ComparisonProduct product,
  List<ComparisonSection> sections, {
  required bool inCompare,
  required bool Function() signedIn,
  required VoidCallback onLogin,
  DiscoverProvider? discovery,
  VoidCallback? onCompare,
}) {
  final detail = _detailSnapshot(product, sections);
  bool? pendingFavorite;
  Widget body(BuildContext dialog, StateSetter rebuild) {
    final summary = detail.product;
    final current = discovery?.products
        .where((p) => p.barcode == summary.barcode)
        .firstOrNull;
    final saved =
        signedIn() &&
        (pendingFavorite ?? current?.isFavorite ?? summary.isFavorite);
    Future<void> favorite() async {
      if (!signedIn()) {
        await showLoginPrompt(
          dialog,
          'Log in to save products to your favorites.',
          onLogin,
        );
        return;
      }
      if (current == null || pendingFavorite != null) return;
      rebuild(() => pendingFavorite = saved);
      try {
        await ProductActions(onLogin: onLogin).favorite(dialog, current);
      } finally {
        if (dialog.mounted) rebuild(() => pendingFavorite = null);
      }
    }

    return ProductDetailBody(
      product: summary.copyWith(isFavorite: saved),
      onFavorite: !signedIn() || current != null && pendingFavorite == null
          ? favorite
          : null,
      detail: detail,
      inCompare: inCompare,
      onCompare: onCompare == null
          ? null
          : () {
              Navigator.pop(dialog);
              onCompare();
            },
      originLabel: 'Compare',
      sourceLabel: product is DiscoveryComparisonProduct
          ? 'Source: Discovery product summary.'
          : 'Source: SpoonFeed comparison.',
    );
  }

  final content = StatefulBuilder(builder: body);
  return showSpoonFeedDialog<void>(
    context,
    builder: (dialog) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      constraints: const BoxConstraints(maxWidth: 560, maxHeight: 618),
      clipBehavior: Clip.antiAlias,
      backgroundColor: AppColors.bgCanvas,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ColoredBox(
            color: AppColors.bgSurface,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      namesRoute: true,
                      header: true,
                      child: Text(
                        'Product details',
                        style: MobileType.title.style(),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close product details',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(dialog),
                  ),
                ],
              ),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: discovery == null
                  ? content
                  : ChangeNotifierProvider<DiscoverProvider>.value(
                      value: discovery,
                      child: Consumer<DiscoverProvider>(
                        builder: (context, _, _) =>
                            StatefulBuilder(builder: body),
                      ),
                    ),
            ),
          ),
        ],
      ),
    ),
  );
}

ProductDetail _detailSnapshot(
  ComparisonProduct item,
  List<ComparisonSection> sections,
) {
  final values = <String, String>{};
  final nutrition = <NutritionRow>[];
  var unit = '100 g or ml';
  for (final section in sections) {
    final isNutrition = section.title.startsWith('Nutrition per ');
    if (isNutrition) unit = section.title.substring('Nutrition per '.length);
    for (final metric in section.metrics) {
      final value = metric.values[item.id];
      if (value == null) continue;
      values[metric.label] = value;
      if (isNutrition) {
        nutrition.add(
          NutritionRow(label: metric.label, value: value, good: false),
        );
      }
    }
  }
  final score = RegExp(
    r'\((\d+(?:\.\d+)?)\)',
  ).firstMatch(values['SpoonFeed grade'] ?? '')?.group(1);
  final summary = item is DiscoveryComparisonProduct
      ? item.source
      : Product(
          barcode: item.id,
          name: item.name,
          brand: item.columnLabel == item.name ? '' : item.columnLabel,
          quantity: '',
          imageUrl: item.image is NetworkImage
              ? (item.image as NetworkImage).url
              : '',
          grade:
              item.grade ??
              (score == null
                  ? '?'
                  : values['SpoonFeed grade']!.split(' ').first),
          score: score == null ? null : double.tryParse(score),
          nutriScore: values['Nutri-Score'] ?? '?',
          greenScore: values['Green-Score'] ?? '?',
          nova: values['Processing (NOVA)'] ?? '?',
          tags: values['Labels']?.split(', ') ?? const [],
          isFavorite: false,
          preferenceFit: null,
        );
  return ProductDetail(
    product: summary,
    gradeBreakdown: const [],
    nutrition: nutrition,
    nutritionUnit: unit,
    ingredients: values['Allergens'] == null
        ? null
        : 'Allergens: ${values['Allergens']}',
    alternatives: const [],
  );
}
