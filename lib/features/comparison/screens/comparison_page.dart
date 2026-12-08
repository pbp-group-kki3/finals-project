import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../controllers/comparison_controller.dart';
import '../data/comparison_models.dart';
import '../data/comparison_fixtures.dart';
import '../widgets/comparison_table.dart';
import 'comparison_form.dart';

class ComparisonPage extends StatefulWidget {
  const ComparisonPage({
    super.key,
    this.controller,
    this.savedId,
    this.sections = fixtureSections,
    this.onAddProduct,
    this.onDetails,
    this.onBack,
    this.onRequestAuthentication,
  });
  final ComparisonController? controller;
  final int? savedId;
  final List<ComparisonSection> sections;
  final VoidCallback? onAddProduct, onBack;
  final ValueChanged<ComparisonProduct>? onDetails;

  /// When supplied, Save requests sign-in through the host instead of saving locally.
  final VoidCallback? onRequestAuthentication;
  @override
  State<ComparisonPage> createState() => _ComparisonPageState();
}

class _ComparisonPageState extends State<ComparisonPage> {
  ComparisonController? _owned;
  ComparisonController get controller =>
      widget.controller ?? (_owned ??= ComparisonController());
  @override
  void dispose() {
    _owned?.dispose();
    super.dispose();
  }

  void _back() {
    if (widget.onBack case final callback?) {
      callback();
    } else {
      Navigator.maybePop(context);
    }
  }

  Future<void> _metadata(
    BuildContext dialogContext,
    SavedComparison? old,
  ) async {
    final store = controller;
    final callback = widget.onRequestAuthentication;
    if (old == null && callback != null) {
      // Authentication is provided by the host. Never synthesize a signed-in session.
      callback();
      return;
    }
    final result = await showDialog<(String, String)>(
      context: dialogContext,
      builder: (_) => ComparisonForm(record: old),
    );
    if (!mounted || result == null) return;
    if (old == null) {
      store.save(result.$1, result.$2);
    } else {
      store.edit(old.id, result.$1, result.$2);
    }
  }

  Future<void> _remove(ComparisonProduct p) async {
    if (await confirmComparisonRemoval(
          context,
          title: 'Remove product?',
          message: '${p.name}\n\nRemove this product from your comparison?',
          action: 'Remove product',
        ) &&
        mounted) {
      controller.remove(p.id);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.mobile.copyWith(visualDensity: VisualDensity.standard),
    child: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final archived = widget.savedId != null;
        final record = archived ? controller.record(widget.savedId!) : null;
        final products = archived
            ? (record?.products ?? [])
            : controller.selected;
        return SpoonFeedSecondaryLayout(
          title: record?.name ?? 'Compare',
          onBack: _back,
          action: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: archived
                      ? (record == null
                            ? null
                            : () => _metadata(context, record))
                      : widget.onAddProduct,
                  child: Text(
                    archived
                        ? 'Edit details'
                        : products.length == 3
                        ? 'Discover'
                        : 'Add product',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: archived
                      ? _back
                      : controller.canCompare && !controller.isSaved
                      ? () => _metadata(context, null)
                      : null,
                  child: Text(
                    archived
                        ? 'Back to Saved'
                        : controller.isSaved
                        ? 'Saved'
                        : 'Save comparison',
                  ),
                ),
              ),
            ],
          ),
          child: ComparisonTable(
            products: List<ComparisonProduct>.from(products),
            sections: widget.sections,
            notes: record?.notes ?? '',
            onDetails: widget.onDetails,
            onRemove: archived ? null : _remove,
          ),
        );
      },
    ),
  );
}
