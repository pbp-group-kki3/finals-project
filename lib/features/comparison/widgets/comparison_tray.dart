import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../controllers/comparison_controller.dart';
import '../services/comparison_models.dart';

/// Shows Discovery’s selected products and enables Compare once the lineup has at least two.
class ComparisonTray extends StatelessWidget {
  const ComparisonTray({
    super.key,
    required this.controller,
    required this.onCompare,
    this.onAddProduct,
    this.limitReached = false,
  });
  final ComparisonController controller;
  final VoidCallback onCompare;
  final VoidCallback? onAddProduct;
  final bool limitReached;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final items = controller.selected;
      if (items.isEmpty) return const SizedBox.shrink();
      return _SelectionFade(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Material(
            color: AppColors.bgSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
              side: const BorderSide(color: AppColors.borderDefault),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.inset),
              child: LayoutBuilder(
                builder: (context, box) {
                  final scale = MediaQuery.textScalerOf(context);
                  final wide =
                      box.maxWidth >= 820 && box.maxWidth >= scale.scale(820);
                  final count = Semantics(
                    liveRegion: limitReached,
                    child: Text(
                      '${items.length} of 3 selected',
                      style: MobileType.control.style(),
                    ),
                  );
                  final clear = TextButton(
                    onPressed: controller.clear,
                    child: const Text('Clear all'),
                  );
                  final compare = FilledButton(
                    onPressed: controller.canCompare ? onCompare : null,
                    child: const Text('Compare now'),
                  );
                  final slots = <Widget>[
                    for (var i = 0; i < ComparisonController.limit; i++)
                      _Slot(
                        product: i < items.length ? items[i] : null,
                        wide: wide,
                        onAdd: onAddProduct,
                        onRemove: i < items.length
                            ? () => controller.remove(items[i].id)
                            : null,
                      ),
                  ];
                  if (wide) {
                    return Row(
                      spacing: AppSpacing.gap,
                      children: [
                        for (final slot in slots) Expanded(child: slot),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [count, clear],
                        ),
                        compare,
                      ],
                    );
                  }
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OverflowBar(
                        alignment: MainAxisAlignment.spaceBetween,
                        children: [count, clear],
                      ),
                      Wrap(
                        spacing: AppSpacing.gap,
                        runSpacing: AppSpacing.gap,
                        children: [
                          for (final slot in slots)
                            SizedBox(
                              width: (box.maxWidth - AppSpacing.gap) / 2,
                              child: slot,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.inset),
                      compare,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _SelectionFade extends StatelessWidget {
  const _SelectionFade({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160),
    builder: (context, opacity, child) =>
        Opacity(opacity: opacity, child: child),
    child: child,
  );
}

class _Slot extends StatelessWidget {
  const _Slot({this.product, required this.wide, this.onAdd, this.onRemove});
  final ComparisonProduct? product;
  final bool wide;
  final VoidCallback? onAdd, onRemove;
  @override
  Widget build(BuildContext context) {
    final p = product;
    final height = MediaQuery.textScalerOf(context).scale(16) + 28;
    if (p == null) {
      return CustomPaint(
        painter: const _DashedOutline(),
        child: SizedBox(
          height: height,
          child: TextButton(
            onPressed: onAdd,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            child: Text(
              wide ? '+ Add a product to compare' : '+ Add product',
              textAlign: TextAlign.center,
              style: MobileType.metadata.style(AppColors.brand),
            ),
          ),
        ),
      );
    }
    return _SelectionFade(
      key: ValueKey(p.id),
      child: Container(
        height: height,
        padding: const EdgeInsetsDirectional.only(start: 8),
        decoration: BoxDecoration(
          color: AppColors.bgCanvas,
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Row(
          children: [
            _GradeBadge(p.grade),
            const SizedBox(width: 6),
            Expanded(
              child: Tooltip(
                message: p.name,
                child: Text(
                  p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MobileType.control.style(),
                ),
              ),
            ),
            IconButton(
              constraints: const BoxConstraints.tightFor(width: 44, height: 44),
              padding: EdgeInsets.zero,
              tooltip: 'Remove ${p.name}',
              onPressed: onRemove,
              icon: const Icon(Icons.close, size: 16),
            ),
          ],
        ),
      ),
    );
  }
}

class _GradeBadge extends StatelessWidget {
  const _GradeBadge(this.grade);
  final String? grade;
  // Grade-tile fills from the mobile Figma library. Unknown grades use its neutral tile.
  static const fills = {
    'A': Color(0xff038141),
    'B': Color(0xff85bb2f),
    'C': Color(0xfffecb02),
    'D': Color(0xffee8100),
    'E': Color(0xffe63e11),
  };
  @override
  Widget build(BuildContext context) {
    final known = fills.containsKey(grade);
    final text = known ? grade! : '?';
    final foreground = known && grade != 'C'
        ? AppColors.textOnBrand
        : AppColors.textPrimary;
    return Semantics(
      label: known ? 'SpoonFeed grade $text' : 'SpoonFeed grade unavailable',
      excludeSemantics: true,
      child: Container(
        width: MediaQuery.textScalerOf(context).scale(16) + 8,
        height: MediaQuery.textScalerOf(context).scale(16) + 8,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: fills[grade] ?? AppColors.bgMuted,
          borderRadius: BorderRadius.circular(AppRadius.cell),
        ),
        child: Text(text, style: MobileType.titleBold.style(foreground)),
      ),
    );
  }
}

class _DashedOutline extends CustomPainter {
  const _DashedOutline();
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(.5),
          const Radius.circular(AppRadius.control),
        ),
      );
    final stroke = Paint()
      ..color = AppColors.borderStrong
      ..style = PaintingStyle.stroke;
    for (final metric in path.computeMetrics()) {
      for (double at = 0; at < metric.length; at += 8) {
        canvas.drawPath(metric.extractPath(at, at + 4), stroke);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline oldDelegate) => false;
}
