import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../controllers/comparison_controller.dart';
import '../data/comparison_models.dart';
import '../data/comparison_fixtures.dart';
import 'comparison_page.dart';
import 'comparison_form.dart';

enum SavedViewState { ready, loading, error }

class SavedComparisonsPage extends StatelessWidget {
  const SavedComparisonsPage({
    super.key,
    required this.controller,
    this.state = SavedViewState.ready,
    this.onRetry,
    this.onBack,
    this.onDetails,
    this.sections = fixtureSections,
  });
  final ComparisonController controller;
  final SavedViewState state;
  final VoidCallback? onRetry, onBack;
  final ValueChanged<ComparisonProduct>? onDetails;
  final List<ComparisonSection> sections;
  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.mobile,
    child: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return SpoonFeedSecondaryLayout(
          title: 'Comparisons',
          onBack: onBack,
          child: switch (state) {
            SavedViewState.loading => const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Loading comparisons',
              ),
            ),
            SavedViewState.error => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load comparisons.'),
                  TextButton(
                    onPressed: onRetry,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
            SavedViewState.ready => ListView(
              children: [
                Text(
                  'SAVED COLLECTION',
                  style: MobileType.eyebrow.style(AppColors.brand),
                ),
                const SizedBox(height: 8),
                if (controller.saved.isEmpty)
                  const Text('No saved comparisons yet.'),
                for (final saved in controller.saved)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(
                          saved.name,
                          style: MobileType.title.style(),
                        ),
                        subtitle: Text('${saved.products.length} products'),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ComparisonPage(
                              controller: controller,
                              savedId: saved.id,
                              onDetails: onDetails,
                              sections: sections,
                            ),
                          ),
                        ),
                        trailing: IconButton(
                          tooltip: 'Delete ${saved.name}',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (await confirmComparisonRemoval(
                                  context,
                                  title: 'Delete comparison?',
                                  message:
                                      'Remove “${saved.name}” from your saved comparisons?',
                                  action: 'Delete comparison',
                                ) &&
                                context.mounted) {
                              controller.delete(saved.id);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                OutlinedButton(
                  onPressed: onBack ?? () => Navigator.maybePop(context),
                  child: const Text('All categories'),
                ),
              ],
            ),
          },
        );
      },
    ),
  );
}
