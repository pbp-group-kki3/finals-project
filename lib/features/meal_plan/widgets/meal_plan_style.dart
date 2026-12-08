import 'package:flutter/material.dart';

abstract final class MealPlanStyle {
  static const Color photoWell = Color(0xFFF1ECDF);
  static const double gutter = 24;
  static const double gap = 8;
  static const double pageBottom = 32;
  static const double tabTop = 16;
  static const double guestTop = 20;
  static const double tabBottom = 29;
}

List<Widget> spaced(
  Iterable<Widget> children, [
  double gap = MealPlanStyle.gap,
]) {
  final items = <Widget>[];
  for (final child in children) {
    if (items.isNotEmpty) {
      items.add(SizedBox(height: gap));
    }
    items.add(child);
  }
  return items;
}
