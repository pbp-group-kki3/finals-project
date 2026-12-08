import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_chips.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../models/product_filters.dart';

/// Opens "Filters & sort". Resolves to the chosen filters on Apply, or null
/// when the dialog is dismissed, so the results stay as they were.
Future<ProductFilters?> showFiltersDialog(
  BuildContext context,
  ProductFilters initial,
) => showSpoonFeedDialog<ProductFilters>(
  context,
  builder: (_) => _FiltersDialog(initial: initial),
);

class _FiltersDialog extends StatefulWidget {
  const _FiltersDialog({required this.initial});

  final ProductFilters initial;

  @override
  State<_FiltersDialog> createState() => _FiltersDialogState();
}

class _FiltersDialogState extends State<_FiltersDialog> {
  // The dialog edits its own draft; the page only sees it after Apply.
  late ProductFilters _draft = widget.initial;

  Set<String> _toggle(Set<String> source, String value) =>
      source.contains(value)
      ? ({...source}..remove(value))
      : {...source, value};

  // One labelled group of chips; [selected] decides which are highlighted.
  Widget _group(
    String title,
    Map<String, String> options,
    bool Function(String key) selected,
    ValueChanged<String> onTap,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 2,
    children: [
      Text(title, style: MobileType.strong.style()),
      SpoonFeedChipGroup(
        children: [
          for (final entry in options.entries)
            SpoonFeedChip(
              label: entry.value,
              dense: true,
              selected: selected(entry.key),
              onPressed: () => onTap(entry.key),
            ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    void update(ProductFilters next) => setState(() => _draft = next);

    // Same surface as SpoonFeedDialog (insets, width cap, radius, 18 padding),
    // but Figma's heading has a close button, which the core dialog doesn't offer.
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.margin),
      constraints: const BoxConstraints(maxWidth: AppDimensions.maxDialogWidth),
      backgroundColor: AppColors.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.inset,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    namesRoute: true,
                    header: true,
                    child: Text('Filters & sort', style: MobileType.page.style()),
                  ),
                ),
                IconButton(
                  tooltip: 'Close filters',
                  onPressed: () => Navigator.pop(context),
                  color: AppColors.borderBrand,
                  constraints: const BoxConstraints.tightFor(
                    width: AppDimensions.touch,
                    height: AppDimensions.touch,
                  ),
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.close, size: AppDimensions.icon),
                ),
              ],
            ),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 430),
                child: SingleChildScrollView(child: _groups(update)),
              ),
            ),
            // Clear only resets the draft; nothing changes until Apply.
            SpoonFeedActionRow(
              secondary: MobileAction(
                'Clear filters',
                () => update(const ProductFilters()),
                style: MobileActionStyle.secondary,
              ),
              primary: MobileAction(
                'Apply filters',
                () => Navigator.pop(context, _draft),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _groups(void Function(ProductFilters) update) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.inset,
    children: [
      _group(
        'Sort by',
        {for (final s in ProductSort.values) s.name: s.label},
        (key) => _draft.sort.name == key,
        (key) =>
            update(_draft.copyWith(sort: ProductSort.values.byName(key))),
      ),
      _group(
        'SpoonFeed grade',
        {for (final g in gradeOptions) g: g},
        _draft.grades.contains,
        (key) => update(_draft.copyWith(grades: _toggle(_draft.grades, key))),
      ),
      _group(
        'Labels and diet',
        labelOptions,
        _draft.labels.contains,
        (key) => update(_draft.copyWith(labels: _toggle(_draft.labels, key))),
      ),
      _group(
        'Processing',
        {for (final p in ProcessingFilter.values) p.name: p.label},
        (key) => _draft.processing.name == key,
        (key) => update(
          _draft.copyWith(processing: ProcessingFilter.values.byName(key)),
        ),
      ),
      _group(
        'Allergens to avoid',
        allergenOptions,
        _draft.avoid.contains,
        (key) => update(_draft.copyWith(avoid: _toggle(_draft.avoid, key))),
      ),
    ],
  );
}
