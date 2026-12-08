import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';

/// Circular favorite toggle matching Figma `03 — Food of the Day` (`1398:18571`, `1412:20815`, `1412:20853`).
class MealFavoriteButton extends StatelessWidget {
  final bool isSaved;
  final VoidCallback? onPressed;
  final bool isLoading;
  final String? tooltip;

  const MealFavoriteButton({
    super.key,
    required this.isSaved,
    required this.onPressed,
    this.isLoading = false,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final label = tooltip ?? (isSaved ? 'Remove saved meal' : 'Save meal');
    final bgColor = isSaved ? AppColors.brandSubtle : AppColors.bgSurface;
    final borderColor = isSaved ? AppColors.borderBrand : AppColors.borderSubtle;

    return Semantics(
      button: true,
      toggled: isSaved,
      label: label,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isLoading ? null : onPressed,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: AppDimensions.touch,
              height: AppDimensions.touch,
              child: Center(
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: bgColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: borderColor, width: 1),
                  ),
                  alignment: Alignment.center,
                  child: isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.brand,
                          ),
                        )
                      : Icon(
                          isSaved ? Icons.favorite : Icons.favorite_border,
                          size: 19,
                          color: AppColors.brand,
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
