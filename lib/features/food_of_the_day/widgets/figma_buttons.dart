import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_controls.dart';

/// Full-width primary green button inheriting [AppTheme.mobile] tokens.
class SpoonFeedPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  const SpoonFeedPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.textOnBrand,
                ),
              )
            : Text(
                label,
                style: MobileType.control.style(AppColors.textOnBrand),
              ),
      ),
    );
  }
}

/// Full-width secondary subtle button inheriting [AppTheme.mobile] tokens.
class SpoonFeedSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  const SpoonFeedSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.textPrimary,
                ),
              )
            : Text(
                label,
                style: MobileType.control.style(AppColors.textPrimary),
              ),
      ),
    );
  }
}

/// Card list item matching Figma `Reference For Mobile` (`1147:11189` / `1147:13245`).
class MobileListItem extends StatelessWidget {
  final String title;
  final String detail;
  final VoidCallback? onTap;

  const MobileListItem({
    super.key,
    required this.title,
    required this.detail,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.control),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.section),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: MobileType.control.style(AppColors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.gap),
                    Text(
                      detail,
                      style: MobileType.body.style(AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.section),
              const Icon(
                AppIcons.chevron,
                size: AppDimensions.icon,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Recipe photograph container matching Figma `Reference For Mobile` (`h=184`, `r=12`).
class RecipePhoto extends StatelessWidget {
  final String? imageUrl;
  final String label;
  final double height;

  const RecipePhoto({
    super.key,
    this.imageUrl,
    this.label = 'No image available',
    this.height = 184,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: imageUrl != null && imageUrl!.isNotEmpty
            ? Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    SpoonFeedImagePlaceholder(label: label),
              )
            : SpoonFeedImagePlaceholder(label: label),
      ),
    );
  }
}
