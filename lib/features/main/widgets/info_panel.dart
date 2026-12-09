import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';

// Bar and dot colors from the Figma detail frame.
const _barSuccess = Color(0xFF22C55E);

/// White rounded panel with a bold heading (Figma "Panel / ...").
class InfoPanel extends StatelessWidget {
  const InfoPanel({
    super.key,
    required this.title,
    required this.children,
    this.verticalPadding = 16,
    this.gap = 8,
  });

  final String title;
  final List<Widget> children;
  final double verticalPadding, gap;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.symmetric(horizontal: 24, vertical: verticalPadding),
    decoration: BoxDecoration(
      color: AppColors.bgSurface,
      border: Border.all(color: AppColors.borderSubtle),
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: MobileType.section.style()),
        for (final child in children) ...[SizedBox(height: gap), child],
      ],
    ),
  );
}

/// "Label ........ value" line used in the nutrition and environment panels.
class PanelRow extends StatelessWidget {
  const PanelRow({
    super.key,
    required this.label,
    required this.value,
    this.lowLevel = false,
  });

  final String label, value;

  // Shows the green dot for nutrients Open Food Facts rates as low.
  final bool lowLevel;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (lowLevel) ...[
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: _barSuccess,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
      ],
      Expanded(
        child: Text(
          label,
          style: MobileType.body.style(AppColors.textSecondary),
        ),
      ),
      const SizedBox(width: 8),
      Text(value, style: MobileType.control.style()),
    ],
  );
}

/// One row of "How the grade is built": label, points and a progress bar.
class GradeBar extends StatelessWidget {
  const GradeBar({
    super.key,
    required this.label,
    required this.points,
    required this.tone,
  });

  final String label;
  final int? points;
  final String tone;

  Color get _fill => switch (tone) {
    'success' => _barSuccess,
    'warning' => AppColors.accent,
    'danger' => AppColors.destructiveFill,
    // Unknown tone: pick by score so the bar is never colorless.
    _ => (points ?? 0) >= 60
        ? _barSuccess
        : (points ?? 0) >= 40
        ? AppColors.accent
        : AppColors.destructiveFill,
  };

  @override
  Widget build(BuildContext context) {
    final value = points?.clamp(0, 100);
    return Semantics(
      label: '$label, ${value == null ? 'not counted' : '$value out of 100'}',
      excludeSemantics: true,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: MobileType.metadata.style(AppColors.textSecondary),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                value == null ? 'Not counted' : '$value / 100',
                style: MobileType.control.style(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Stack(
              children: [
                Container(height: 8, color: AppColors.bgSubtle),
                if (value != null)
                  FractionallySizedBox(
                    widthFactor: value / 100,
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: _fill,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
