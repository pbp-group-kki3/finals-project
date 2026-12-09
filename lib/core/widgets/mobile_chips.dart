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
    this.readOnly = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool selected, removable, dense, readOnly;
  @override
  Widget build(BuildContext context) {
    final enabled = !readOnly && onPressed != null;
    final styled = enabled || readOnly;
    final color = styled
        ? (selected ? AppColors.brand : AppColors.textPrimary)
        : AppColors.textMuted;
    return Semantics(
      button: !readOnly,
      enabled: enabled,
      selected: selected,
      label: removable ? 'Remove $label' : label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: enabled ? onPressed : null,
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
                    color: styled
                        ? (selected
                              ? AppColors.brandSubtle
                              : AppColors.bgSurface)
                        : AppColors.bgSubtle,
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: selected && styled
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
    this.runSpacing = AppSpacing.iconGap,
  });
  final List<SpoonFeedChip> children;
  final bool scrollable;
  final double runSpacing;
  @override
  Widget build(BuildContext context) => scrollable
      ? SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(spacing: AppSpacing.iconGap, children: children),
        )
      : Wrap(
          spacing: AppSpacing.iconGap,
          runSpacing: runSpacing,
          children: children,
        );
}
