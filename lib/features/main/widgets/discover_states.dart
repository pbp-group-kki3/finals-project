import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';

/// Placeholder rows shown while Open Food Facts answers (Figma "Loading results").
class ResultsSkeleton extends StatelessWidget {
  const ResultsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: 'Searching. Getting products from Open Food Facts',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Text(
              'SEARCHING',
              style: MobileType.eyebrow.style(AppColors.textBrand),
            ),
          ),
          const SizedBox(height: 8),
          ExcludeSemantics(
            child: Text(
              'Getting products from Open Food Facts…',
              style: MobileType.body.style(AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < 3; i++) ...[
            const _SkeletonRow(),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    height: 56,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: AppColors.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FractionallySizedBox(
          widthFactor: 0.62,
          child: Container(
            height: 16,
            decoration: BoxDecoration(
              color: AppColors.bgMuted,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ),
        const SizedBox(height: 8),
        FractionallySizedBox(
          widthFactor: 0.81,
          child: Container(
            height: 12,
            decoration: BoxDecoration(
              color: AppColors.bgSubtle,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ),
      ],
    ),
  );
}

/// "No products found" with a way back to the full list (Figma "No product results").
class NoResultsView extends StatelessWidget {
  const NoResultsView({super.key, required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('No products found', style: MobileType.page.style()),
      const SizedBox(height: 8),
      Text(
        'Try another search or remove filters to see more products.',
        style: MobileType.body.style(AppColors.textSecondary),
      ),
      const SizedBox(height: 8),
      SpoonFeedActionRow(primary: MobileAction('Clear filters', onClear)),
    ],
  );
}

/// "Products unavailable" with a retry (Figma "Load failed").
class LoadFailedView extends StatelessWidget {
  const LoadFailedView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Products unavailable', style: MobileType.page.style()),
      const SizedBox(height: 8),
      Text(
        message ?? 'Product data could not be loaded. Try again.',
        style: MobileType.body.style(AppColors.textSecondary),
      ),
      const SizedBox(height: 8),
      SpoonFeedActionRow(primary: MobileAction('Retry', onRetry)),
    ],
  );
}
