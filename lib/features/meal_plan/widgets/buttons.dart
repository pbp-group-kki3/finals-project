import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_type.dart';

enum MealPlanButtonTone { primary, secondary, ghost }

class MealPlanButton extends StatelessWidget {
  const MealPlanButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = MealPlanButtonTone.primary,
    this.height = 44,
    this.busy = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final MealPlanButtonTone tone;
  final double height;
  final bool busy;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      MealPlanButtonTone.primary => (AppColors.brand, AppColors.textOnBrand),
      MealPlanButtonTone.secondary => (
        AppColors.bgSubtle,
        AppColors.textPrimary,
      ),
      MealPlanButtonTone.ghost => (Colors.transparent, AppColors.textBrand),
    };
    final side = tone == MealPlanButtonTone.secondary
        ? const BorderSide(color: AppColors.borderDefault, width: 1.5)
        : BorderSide.none;
    final style = MobileType.control.style(foreground);
    final text = busy
        ? Text.rich(
            TextSpan(
              children: [
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: SizedBox.square(
                      dimension: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: foreground,
                      ),
                    ),
                  ),
                ),
                TextSpan(text: label),
              ],
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          )
        : Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
    final button = TextButton(
      onPressed: busy ? null : onPressed,
      style: TextButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        disabledBackgroundColor: background,
        disabledForegroundColor: foreground,
        overlayColor: tone == MealPlanButtonTone.ghost
            ? AppColors.brand
            : foreground,
        minimumSize: Size(0, height),
        padding: EdgeInsets.symmetric(horizontal: height < 44 ? 12 : 16),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: style,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: side,
        ),
      ),
      child: text,
    );
    final sized = SizedBox(
      width: expand ? double.infinity : null,
      height: height,
      child: button,
    );
    return onPressed == null && !busy
        ? Opacity(opacity: 0.5, child: sized)
        : sized;
  }
}

class ButtonPair extends StatelessWidget {
  const ButtonPair({super.key, required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: first),
        const SizedBox(width: 12),
        Expanded(child: second),
      ],
    );
  }
}

class LinkText extends StatelessWidget {
  const LinkText(this.label, {super.key, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      style: MobileType.control.style(AppColors.textBrand),
    );
    final tap = onTap;
    if (tap == null) {
      return text;
    }
    return Semantics(
      button: true,
      child: InkWell(
        onTap: tap,
        borderRadius: BorderRadius.circular(4),
        child: text,
      ),
    );
  }
}
