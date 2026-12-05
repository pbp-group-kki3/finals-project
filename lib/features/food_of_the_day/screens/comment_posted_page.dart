import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/meal_comment.dart';
import '../widgets/spoonfeed_header.dart';
import '../widgets/figma_buttons.dart';

/// Confirmation screen shown after posting a comment matching Figma MB43 (`MB43 — Meal comment posted`).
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
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: const SpoonFeedHeader(),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Community comments',
            style: AppTypography.h2Serif(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 16),
          Text(
            'COMMENT POSTED',
            style: AppTypography.overline(color: AppColors.textBrand),
          ),
          const SizedBox(height: 16),
          Text(
            recipeTitle,
            style: AppTypography.h3(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 16),
          Text(
            '${comment.username} · Just now',
            style: AppTypography.body(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Text(
            comment.text,
            style: AppTypography.body(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          SpoonFeedPrimaryButton(
            label: 'Back to recipe',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
