import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/mobile_tokens.dart';
import '../theme/mobile_type.dart';

enum MobileActionStyle { primary, secondary, destructive }

/// A null callback disables the action. The caller owns its behavior and state.
class MobileAction extends StatelessWidget {
  const MobileAction(
    this.label,
    this.onPressed, {
    super.key,
    this.style = MobileActionStyle.primary,
  });
  final String label;
  final VoidCallback? onPressed;
  final MobileActionStyle style;

  static TextStyle get labelStyle =>
      MobileType.control.style().copyWith(fontSize: 14, height: 20 / 14);
  double preferredWidth(BuildContext context) {
    final text = TextPainter(
      text: TextSpan(text: label, style: labelStyle),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = text.width.ceilToDouble() + 2 * AppSpacing.section;
    text.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final secondary = style == MobileActionStyle.secondary;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: switch (style) {
          MobileActionStyle.primary => AppColors.brand,
          MobileActionStyle.secondary => AppColors.bgSubtle,
          MobileActionStyle.destructive => AppColors.destructiveFill,
        },
        foregroundColor: secondary
            ? AppColors.textPrimary
            : AppColors.textOnBrand,
        disabledBackgroundColor: AppColors.bgSubtle,
        disabledForegroundColor: AppColors.textMuted,
        side: secondary
            ? const BorderSide(color: AppColors.borderDefault)
            : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        minimumSize: const Size(0, AppDimensions.touch),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.section,
          vertical: AppSpacing.micro,
        ),
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: labelStyle,
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

class SpoonFeedActionRow extends StatelessWidget {
  const SpoonFeedActionRow({super.key, required this.primary, this.secondary});
  final MobileAction primary;
  final MobileAction? secondary;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final first = secondary;
      if (first == null) {
        return SizedBox(width: double.infinity, child: primary);
      }
      if ((box.maxWidth - AppSpacing.gap) / 2 <
          math.max(
            first.preferredWidth(context),
            primary.preferredWidth(context),
          )) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.gap,
          children: [first, primary],
        );
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.gap,
          children: [
            Expanded(child: first),
            Expanded(child: primary),
          ],
        ),
      );
    },
  );
}

/// The parent anchors this area in Scaffold.bottomNavigationBar. SafeArea consumes
/// the platform inset. The 8 px top and 16 px bottom gaps are design padding.
class SpoonFeedWorkflowActions extends StatelessWidget {
  const SpoonFeedWorkflowActions({
    super.key,
    required this.primary,
    this.secondary,
  });
  final MobileAction primary;
  final MobileAction? secondary;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.margin,
        AppSpacing.gap,
        AppSpacing.margin,
        AppSpacing.section + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppDimensions.maxActionWidth,
          ),
          child: SpoonFeedActionRow(primary: primary, secondary: secondary),
        ),
      ),
    ),
  );
}

class SpoonFeedCollectionButton extends StatelessWidget {
  const SpoonFeedCollectionButton.favorite({
    super.key,
    required this.selected,
    required this.label,
    required this.onPressed,
  }) : _heart = true;
  const SpoonFeedCollectionButton.bookmark({
    super.key,
    required this.selected,
    required this.label,
    required this.onPressed,
  }) : _heart = false;
  final bool selected, _heart;
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final icon = _heart
        ? (selected ? Icons.favorite : Icons.favorite_border)
        : (selected ? Icons.bookmark : Icons.bookmark_border);
    return Semantics(
      selected: selected,
      child: IconButton(
        tooltip: label,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 44, height: 44),
        visualDensity: VisualDensity.standard,
        icon: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: enabled
                ? (selected ? AppColors.brandSubtle : AppColors.bgSurface)
                : AppColors.bgSubtle,
            border: Border.all(
              color: enabled && selected
                  ? AppColors.borderBrand
                  : AppColors.borderDefault,
            ),
          ),
          child: Icon(
            icon,
            size: 19,
            color: enabled ? AppColors.brand : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}
