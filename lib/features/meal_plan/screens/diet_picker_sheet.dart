import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_chips.dart';
import '../models/plan_form_options.dart';
import '../widgets/buttons.dart';
import '../widgets/sheets.dart';

Future<List<String>?> showDietPicker(
  BuildContext context, {
  required List<Choice> choices,
  required List<String> selected,
}) {
  return showMealPlanSheet<List<String>>(
    context: context,
    builder: (_) => DietPickerSheet(choices: choices, initial: selected),
  );
}

class DietPickerSheet extends StatefulWidget {
  const DietPickerSheet({
    super.key,
    required this.choices,
    required this.initial,
  });

  final List<Choice> choices;
  final List<String> initial;

  @override
  State<DietPickerSheet> createState() => _DietPickerSheetState();
}

class _DietPickerSheetState extends State<DietPickerSheet> {
  late List<String> _selected = [...widget.initial];

  void _toggle(String key) {
    setState(() {
      _selected = _selected.contains(key)
          ? [
              for (final item in _selected)
                if (item != key) item,
            ]
          : [
              for (final choice in widget.choices)
                if (choice.key == key || _selected.contains(choice.key))
                  choice.key,
            ];
    });
  }

  @override
  Widget build(BuildContext context) {
    return SheetFrame(
      children: [
        Text('Diet', style: MobileType.section.style()),
        Text(
          'Select all that apply. Leave all unselected for no preference.',
          style: MobileType.metadata.style(AppColors.textMuted),
        ),
        Wrap(
          spacing: AppSpacing.iconGap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final choice in widget.choices)
              SpoonFeedChip(
                label: choice.label,
                dense: true,
                selected: _selected.contains(choice.key),
                onPressed: () => _toggle(choice.key),
              ),
          ],
        ),
        MealPlanButton(
          label: 'Done',
          onPressed: () => Navigator.of(context).pop(_selected),
        ),
      ],
    );
  }
}
