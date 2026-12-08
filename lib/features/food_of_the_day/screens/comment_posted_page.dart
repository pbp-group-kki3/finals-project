import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../models/meal_comment.dart';
import '../widgets/figma_buttons.dart';

/// Confirmation screen matching Figma `Reference For Mobile` (`1147:11770 — Meal comment posted`).
class CommentPostedPage extends StatelessWidget {
  final String recipeTitle;
  final MealComment comment;

  const CommentPostedPage({
    super.key,
    required this.recipeTitle,
    required this.comment,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.mobile,
      child: SpoonFeedSecondaryLayout(
        title: 'Community comments',
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Text(
              'COMMENT POSTED',
              style: MobileType.eyebrow.style(AppColors.textBrand),
            ),
            const SizedBox(height: AppSpacing.gap),
            Text(
              recipeTitle,
              style: MobileType.section.style(AppColors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.gap),
            Text(
              '${comment.username} · Just now',
              style: MobileType.body.style(AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.gap),
            Text(
              comment.text,
              style: MobileType.body.style(AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.gap),
            SpoonFeedPrimaryButton(
              label: 'Back to recipe',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
