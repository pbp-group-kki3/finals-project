import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/mobile_tokens.dart';

enum AppBreakpoint {
  compact,
  medium,
  expanded;

  static AppBreakpoint fromWidth(double width) {
    if (width < 600) return compact;
    if (width < 1024) return medium;
    return expanded;
  }

  double get gutter => switch (this) {
    compact => AppSpacing.margin,
    medium => 32,
    expanded => 40,
  };
}

/// Equal-width cells with content-driven heights. The surrounding page owns scrolling.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minItemWidth = 168,
    this.spacing = AppSpacing.inset,
  }) : assert(minItemWidth > 0),
       assert(spacing >= 0);
  final List<Widget> children;
  final double minItemWidth, spacing;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = box.hasBoundedWidth ? box.maxWidth : minItemWidth;
      final columns = math.max(
        1,
        ((width + spacing) / (minItemWidth + spacing)).floor(),
      );
      final cell = (width - (columns - 1) * spacing) / columns;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (final child in children) SizedBox(width: cell, child: child),
        ],
      );
    },
  );
}
