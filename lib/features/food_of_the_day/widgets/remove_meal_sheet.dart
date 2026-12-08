import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_controls.dart';
import 'figma_buttons.dart';

/// Confirmation sheet matching Figma `Reference For Mobile` (`1147:13121`).
Future<bool?> showRemoveSavedMealSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: AppColors.bgCanvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
    ),
    builder: (ctx) => Theme(
      data: AppTheme.mobile,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.margin,
            AppSpacing.section,
            AppSpacing.margin,
            AppSpacing.margin,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Remove saved meal?',
                style: MobileType.page.style(AppColors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.gap),
              Text(
                'Remove this item from your saved collection?',
                style: MobileType.body.style(AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.gap),
              SizedBox(
                width: double.infinity,
                child: SpoonFeedDestructiveButton(
                  label: 'Remove meal',
                  onPressed: () => Navigator.of(ctx).pop(true),
                ),
              ),
              const SizedBox(height: AppSpacing.gap),
              SpoonFeedSecondaryButton(
                label: 'Cancel',
                onPressed: () => Navigator.of(ctx).pop(false),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
