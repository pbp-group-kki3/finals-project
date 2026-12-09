import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../../../core/widgets/mobile_controls.dart';
import '../controllers/comparison_controller.dart';
import '../services/comparison_models.dart';
import '../services/comparison_api.dart';
import '../widgets/comparison_scope.dart';
import '../widgets/comparison_load.dart';
import 'comparison_page.dart';

enum SavedViewState { ready, loading, error }

/// Lists the member’s saved lineups. Tapping a row reopens it by its saved record ID.
class SavedComparisonsPage extends StatelessWidget {
  const SavedComparisonsPage({
    super.key,
    this.controller,
    this.state = SavedViewState.ready,
    this.onRetry,
    this.onBack,
    this.onDetails,
    this.sections,
  });
  final ComparisonController? controller;
  final SavedViewState state;
  final VoidCallback? onRetry, onBack;
  final ValueChanged<ComparisonProduct>? onDetails;
  final List<ComparisonSection>? sections;

  @override
  Widget build(BuildContext context) => ComparisonScope(
    controller: controller,
    builder: (context, store) => Theme(
      data: AppTheme.mobile,
      child: SpoonFeedSecondaryLayout(
        title: 'Comparisons',
        onBack: onBack,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => switch (state) {
            SavedViewState.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            SavedViewState.error => Center(
              child: TextButton(
                onPressed: onRetry,
                child: const Text('Try again'),
              ),
            ),
            SavedViewState.ready => ComparisonLoad<List<SavedComparison>>(
              key: ValueKey((store, store.collectionVersion)),
              load: store.loadCollection,
              builder: (records) => ListView(
                children: [
                  Text(
                    'SAVED COLLECTION',
                    style: MobileType.eyebrow.style(AppColors.brand),
                  ),
                  const SizedBox(height: 8),
                  if (records.isEmpty) const Text('No saved comparisons yet.'),
                  for (final record in records)
                    Card(
                      child: ListTile(
                        title: Text(record.name),
                        subtitle: Text('${record.products.length} products'),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ComparisonPage(
                              controller: store,
                              savedId: record.id,
                              sections: sections,
                              onDetails: onDetails,
                            ),
                          ),
                        ),
                        trailing: IconButton(
                          tooltip: 'Delete ${record.name}',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => showComparisonSessionDialog(
                            context,
                            store,
                            _DeleteComparison(
                              store,
                              record,
                              store.sessionVersion,
                            ),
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
            ),
          },
        ),
      ),
    ),
  );
}

class _DeleteComparison extends StatefulWidget {
  const _DeleteComparison(this.store, this.record, this.sessionVersion);
  final ComparisonController store;
  final SavedComparison record;
  final int sessionVersion;
  @override
  State<_DeleteComparison> createState() => _DeleteComparisonState();
}

class _DeleteComparisonState extends State<_DeleteComparison> {
  bool busy = false;
  String? error;
  Future<void> submit() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      widget.store.syncSession();
      if (widget.store.sessionVersion != widget.sessionVersion) {
        throw const ComparisonFailure(
          'Your session changed. Reopen the collection.',
        );
      }
      await widget.store.delete(widget.record.id);
      if (mounted) Navigator.pop(context);
    } on ComparisonFailure catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      scrollable: true,
      title: const Text('Delete comparison?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Remove “${widget.record.name}” from your saved comparisons?'),
          if (error != null) Text(error!),
        ],
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        SpoonFeedDestructiveButton(
          label: busy ? 'Deleting…' : 'Delete comparison',
          onPressed: busy ? null : submit,
        ),
      ],
    ),
  );
}
