import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';

/// Shared empty state card matching Figma `Reference For Mobile` (`1421:33850`, `1412:22139`, `1421:33815`, `1307:16553`).
class EmptyStateCard extends StatelessWidget {
  final String title;
  final String message;

  const EmptyStateCard({
    super.key,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: MobileType.section.style(AppColors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.gap),
          Text(
            message,
            style: MobileType.body.style(AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
