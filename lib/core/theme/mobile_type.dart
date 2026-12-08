import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Compact mobile specimens. Bundled fonts keep shell metrics stable offline.
enum MobileType {
  editorialDisplay(22, 28, FontWeight.w400, serif: true),
  editorialHeading(20, 25, FontWeight.w400, serif: true),
  page(18, 24, FontWeight.w700),
  section(15, 20, FontWeight.w700),
  title(13, 17, FontWeight.w600),
  titleBold(13, 17, FontWeight.w700),
  body(12, 17, FontWeight.w400),
  reading(13, 19, FontWeight.w400),
  control(12, 16, FontWeight.w600),
  strong(12, 16, FontWeight.w700),
  supporting(12, 16, FontWeight.w500),
  metadata(11, 15, FontWeight.w500),
  secondary(11, 15, FontWeight.w400),
  metadataStrong(11, 15, FontWeight.w600),
  eyebrow(10, 14, FontWeight.w700),
  navigation(12, 16, FontWeight.w400);

  const MobileType(this.size, this.line, this.weight, {this.serif = false});
  final double size, line;
  final FontWeight weight;
  final bool serif;
  TextStyle style([Color color = AppColors.textPrimary]) => TextStyle(
    color: color,
    fontFamily: serif ? 'SpoonFeed Young Serif' : 'SpoonFeed Inter',
    fontSize: size,
    height: line / size,
    fontWeight: weight,
    fontVariations: serif
        ? null
        : [FontVariation('wght', weight.value.toDouble())],
    letterSpacing: 0,
  );
}
