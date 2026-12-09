import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import '../../main/widgets/product_card.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_controls.dart';
import '../data/comparison_models.dart';

class ComparisonTable extends StatefulWidget {
  const ComparisonTable({
    super.key,
    required this.products,
    required this.sections,
    this.notes = '',
    this.onDetails,
    this.onRemove,
  });
  final List<ComparisonProduct> products;
  final List<ComparisonSection> sections;
  final String notes;
  final ValueChanged<ComparisonProduct>? onDetails, onRemove;
  @override
  State<ComparisonTable> createState() => _ComparisonTableState();
}

class _ComparisonTableState extends State<ComparisonTable> {
  final _horizontal = ScrollController(), _vertical = ScrollController();
  @override
  void dispose() {
    _horizontal.dispose();
    _vertical.dispose();
    super.dispose();
  }

  Widget _columns(Widget Function(int, ComparisonProduct) cell) =>
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, p) in widget.products.indexed) ...[
              if (index > 0) const SizedBox(width: AppSpacing.gap),
              Expanded(child: cell(index, p)),
            ],
          ],
        ),
      );
  @override
  Widget build(BuildContext context) {
    final count = widget.products.length;
    if (count == 0) {
      return const Center(child: Text('Select products to compare.'));
    }
    return LayoutBuilder(
      builder: (context, box) {
        final minColumn = count == 3 ? 167.0 : 132.0;
        final width = math.max(
          box.maxWidth,
          minColumn * count + AppSpacing.gap * (count - 1),
        );
        final overflows = width > box.maxWidth;
        final alignment = overflows ? TextAlign.center : TextAlign.start;
        final ids = widget.products.map((p) => p.id);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$count selected${overflows ? '   ·   Swipe to compare all $count' : ''}',
              style: MobileType.metadata.style(AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.inset),
            Expanded(
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  scrollbars: false,
                  dragDevices: {...PointerDeviceKind.values},
                ),
                child: Scrollbar(
                  controller: _horizontal,
                  thumbVisibility: overflows,
                  notificationPredicate: (n) =>
                      n.metrics.axis == Axis.horizontal,
                  child: SingleChildScrollView(
                    key: const ValueKey('comparison-horizontal'),
                    scrollDirection: Axis.horizontal,
                    controller: _horizontal,
                    child: SizedBox(
                      width: width,
                      child: Column(
                        children: [
                          _columns(
                            (i, p) => Padding(
                              padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
                              child: Text(
                                p.columnLabel,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: MobileType.metadataStrong.style(
                                  AppColors.brand,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: ListView(
                              key: const ValueKey('comparison-vertical'),
                              controller: _vertical,
                              padding: const EdgeInsets.only(bottom: 16),
                              children: [
                                _columns(
                                  (i, p) => _ProductCard(
                                    product: p,
                                    number: i + 1,
                                    onDetails: widget.onDetails,
                                    onRemove: widget.onRemove,
                                  ),
                                ),
                                if (widget.notes.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      widget.notes,
                                      textAlign: alignment,
                                      style: MobileType.body.style(),
                                    ),
                                  ),
                                if (count >= 2)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      '“Better” highlights the best available values.',
                                      textAlign: alignment,
                                      style: MobileType.body.style(
                                        AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                for (final section in widget.sections) ...[
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      section.title,
                                      textAlign: alignment,
                                      style: MobileType.section.style(),
                                    ),
                                  ),
                                  for (final metric in section.metrics) ...[
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        top: 8,
                                        bottom: 4,
                                      ),
                                      child: Text(
                                        metric.label,
                                        textAlign: alignment,
                                        style: MobileType.control.style(
                                          AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    _columns((i, p) {
                                      final better = metric.isBetter(p.id, ids);
                                      return Container(
                                        constraints: const BoxConstraints(
                                          minHeight: 44,
                                        ),
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: better
                                              ? AppColors.successSubtle
                                              : AppColors.bgSurface,
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.cell,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                metric.values[p.id] ??
                                                    'Not available',
                                                style: MobileType.control
                                                    .style(),
                                              ),
                                            ),
                                            if (better)
                                              Flexible(
                                                child: Text(
                                                  '✓ Better',
                                                  textAlign: TextAlign.end,
                                                  style: MobileType.metadata
                                                      .style(AppColors.brand),
                                                ),
                                              ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.number,
    this.onDetails,
    this.onRemove,
  });
  final ComparisonProduct product;
  final int number;
  final ValueChanged<ComparisonProduct>? onDetails, onRemove;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.control),
    ),
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 106,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (product.image == null)
                  const SpoonFeedImage(label: 'No image available')
                else
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.cell),
                    child: Image(
                      image: product.image!,
                      fit: BoxFit.cover,
                      semanticLabel: product.name,
                      errorBuilder: (_, _, _) =>
                          const SpoonFeedImagePlaceholder(),
                    ),
                  ),
                PositionedDirectional(
                  start: 8,
                  top: 6,
                  child: Text(
                    'PRODUCT $number',
                    style: MobileType.eyebrow.style(AppColors.brand),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(product.name, style: MobileType.title.style()),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: ProductDetailsButton(
                  onPressed: onDetails == null
                      ? null
                      : () => onDetails!(product),
                ),
              ),
              if (onRemove != null) ...[
                const SizedBox(width: 6),
                SizedBox.square(
                  dimension: AppDimensions.touch,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.bgSubtle,
                            borderRadius: BorderRadius.circular(AppRadius.cell),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove ${product.name}',
                        onPressed: () => onRemove!(product),
                        icon: const Icon(AppIcons.delete, size: 20),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    ),
  );
}
