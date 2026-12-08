import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/mobile_tokens.dart';
import '../theme/mobile_type.dart';

/// In removable mode, activating the entire chip invokes the removal callback.
class SpoonFeedChip extends StatelessWidget {
  const SpoonFeedChip({
    super.key,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.removable = false,
    this.dense = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool selected, removable, dense;
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = enabled
        ? (selected ? AppColors.brand : AppColors.textPrimary)
        : AppColors.textMuted;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: removable ? 'Remove $label' : label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: dense ? 34 : 44),
              child: Align(
                widthFactor: 1,
                heightFactor: 1,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 27),
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  decoration: ShapeDecoration(
                    color: enabled
                        ? (selected
                              ? AppColors.brandSubtle
                              : AppColors.bgSurface)
                        : AppColors.bgSubtle,
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: selected && enabled
                            ? AppColors.borderBrand
                            : AppColors.borderDefault,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.micro,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          style:
                              (selected
                                      ? MobileType.metadataStrong
                                      : MobileType.secondary)
                                  .style(color),
                        ),
                      ),
                      if (removable) Icon(Icons.close, size: 12, color: color),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SpoonFeedChipGroup extends StatelessWidget {
  const SpoonFeedChipGroup({
    super.key,
    required this.children,
    this.scrollable = false,
  });
  final List<SpoonFeedChip> children;
  final bool scrollable;
  @override
  Widget build(BuildContext context) => scrollable
      ? SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(spacing: AppSpacing.iconGap, children: children),
        )
      : Wrap(
          spacing: AppSpacing.iconGap,
          runSpacing: AppSpacing.iconGap,
          children: children,
        );
}
