import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/mobile_tokens.dart';
import '../theme/mobile_type.dart';
import 'mobile_actions.dart';

class SpoonFeedSearchField extends StatelessWidget {
  const SpoonFeedSearchField({
    super.key,
    required this.controller,
    required this.onSubmitted,
    this.onChanged,
    this.onClear,
    this.enabled = true,
    this.hint = 'Search',
    this.label = 'Search',
  });
  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;
  final String hint, label;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.mobile,
    child: ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        Widget action(String tooltip, IconData icon, VoidCallback callback) =>
            IconButton(
              tooltip: tooltip,
              icon: Icon(icon, size: AppDimensions.icon),
              onPressed: enabled ? callback : null,
              color: AppColors.brand,
              visualDensity: VisualDensity.standard,
              constraints: const BoxConstraints.tightFor(width: 44, height: 44),
              padding: EdgeInsets.zero,
            );
        return Semantics(
          label: label,
          child: TextField(
            controller: controller,
            enabled: enabled,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            textInputAction: TextInputAction.search,
            style: MobileType.body.style(),
            decoration: InputDecoration(
              isDense: true,
              constraints: BoxConstraints.tightFor(
                height:
                    (MediaQuery.textScalerOf(context).scale(12) * 17 / 12 + 24)
                        .clamp(44.0, double.infinity),
              ),
              fillColor: enabled ? AppColors.bgSurface : AppColors.bgSubtle,
              hintText: hint,
              suffixIconConstraints: const BoxConstraints(minHeight: 44),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (value.text.isNotEmpty)
                    action('Clear search', Icons.close, () {
                      controller.clear();
                      onChanged?.call('');
                      onClear?.call();
                    }),
                  action(
                    'Submit search',
                    AppIcons.search,
                    () => onSubmitted(controller.text),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class SpoonFeedAdjustmentButton extends StatelessWidget {
  const SpoonFeedAdjustmentButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = AppIcons.filter,
    this.activeCount = 0,
  }) : assert(activeCount >= 0);
  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  final int activeCount;
  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      IconButton.filled(
        tooltip: activeCount > 0 ? '$label ($activeCount)' : label,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.brand,
          foregroundColor: AppColors.textOnBrand,
          disabledBackgroundColor: AppColors.bgSubtle,
          disabledForegroundColor: AppColors.textMuted,
          visualDensity: VisualDensity.standard,
          fixedSize: const Size.square(44),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: Icon(icon, size: 20),
      ),
      if (activeCount > 0)
        PositionedDirectional(
          end: -2,
          top: -4,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Container(
                alignment: Alignment.center,
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 3),
                decoration: const ShapeDecoration(
                  shape: StadiumBorder(),
                  color: AppColors.brandSubtle,
                ),
                child: Text(
                  '$activeCount',
                  style: MobileType.metadataStrong.style(AppColors.brand),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class SpoonFeedInlineAction extends StatelessWidget {
  const SpoonFeedInlineAction({
    super.key,
    required this.input,
    required this.action,
  });
  final Widget input;
  final MobileAction action;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (box.maxWidth - action.preferredWidth(context) - AppSpacing.gap <
          100) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.gap,
          children: [input, action],
        );
      }
      return Row(
        spacing: AppSpacing.gap,
        children: [
          Expanded(child: input),
          action,
        ],
      );
    },
  );
}
