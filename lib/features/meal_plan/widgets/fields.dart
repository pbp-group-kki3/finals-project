import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../models/plan_form_options.dart';
import 'meal_plan_style.dart';

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.small = false});

  final String text;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: (small ? MobileType.metadataStrong : MobileType.control).style(),
    );
  }
}

class _FieldNotes extends StatelessWidget {
  const _FieldNotes({this.helper, this.error});

  final String? helper;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final helperText = helper;
    final errorText = error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (helperText != null) ...[
          const SizedBox(height: MealPlanStyle.gap),
          Text(
            helperText,
            style: MobileType.secondary.style(AppColors.textMuted),
          ),
        ],
        if (errorText != null) ...[
          const SizedBox(height: MealPlanStyle.gap),
          Text(errorText, style: MobileType.secondary.style(AppColors.danger)),
        ],
      ],
    );
  }
}

OutlineInputBorder _border(Color color, double width) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.control),
    borderSide: BorderSide(color: color, width: width),
  );
}

class MealPlanTextField extends StatelessWidget {
  const MealPlanTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.error,
    this.number = false,
    this.smallLabel = false,
    this.muted = false,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final String? error;
  final bool number;
  final bool smallLabel;
  final bool muted;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final hasError = error != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(label, small: smallLabel),
        const SizedBox(height: MealPlanStyle.gap),
        TextField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: number ? TextInputType.number : TextInputType.text,
          inputFormatters: number
              ? [FilteringTextInputFormatter.digitsOnly]
              : null,
          textCapitalization: number
              ? TextCapitalization.none
              : TextCapitalization.sentences,
          style: MobileType.body.style(
            muted ? AppColors.textTertiary : AppColors.textPrimary,
          ),
          cursorColor: AppColors.brand,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: AppColors.bgSurface,
            hintText: hint,
            hintStyle: MobileType.body.style(AppColors.textTertiary),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 15.5,
            ),
            border: _border(AppColors.borderDefault, 1.5),
            enabledBorder: _border(
              hasError ? AppColors.danger : AppColors.borderDefault,
              1.5,
            ),
            focusedBorder: _border(
              hasError ? AppColors.danger : AppColors.borderBrand,
              2,
            ),
          ),
        ),
        _FieldNotes(helper: helper, error: error),
      ],
    );
  }
}

class TapField extends StatelessWidget {
  const TapField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.placeholder = false,
    this.caret = false,
    this.smallLabel = false,
    this.muted = false,
    this.helper,
    this.error,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool placeholder;
  final bool caret;
  final bool smallLabel;
  final bool muted;
  final String? helper;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final color = placeholder || muted
        ? AppColors.textTertiary
        : AppColors.textPrimary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(label, small: smallLabel),
        const SizedBox(height: MealPlanStyle.gap),
        Semantics(
          button: true,
          label: label,
          value: value,
          child: Material(
            color: AppColors.bgSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.control),
              side: BorderSide(
                color: error != null
                    ? AppColors.danger
                    : AppColors.borderDefault,
                width: 1.5,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  caret ? '$value  ▾' : value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MobileType.body.style(color),
                ),
              ),
            ),
          ),
        ),
        _FieldNotes(helper: helper, error: error),
      ],
    );
  }
}

MenuStyle _menuStyle(double width) {
  return MenuStyle(
    backgroundColor: const WidgetStatePropertyAll(AppColors.bgSurface),
    surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
    elevation: const WidgetStatePropertyAll(4),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 4)),
    minimumSize: WidgetStatePropertyAll(Size(width, 0)),
    maximumSize: WidgetStatePropertyAll(Size(width, 320)),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        side: const BorderSide(color: AppColors.borderDefault),
      ),
    ),
  );
}

ButtonStyle _menuItemStyle() {
  return ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16)),
    textStyle: WidgetStatePropertyAll(MobileType.body.style()),
    foregroundColor: const WidgetStatePropertyAll(AppColors.textPrimary),
    iconColor: const WidgetStatePropertyAll(AppColors.brand),
  );
}

void _toggle(MenuController controller) {
  if (controller.isOpen) {
    controller.close();
  } else {
    controller.open();
  }
}

class ChoiceMenuField extends StatelessWidget {
  const ChoiceMenuField({
    super.key,
    required this.label,
    required this.choices,
    required this.selected,
    required this.onSelected,
    this.placeholderKey = '',
    this.smallLabel = false,
    this.muted = false,
    this.enabled = true,
    this.caret = true,
  });

  final String label;
  final List<Choice> choices;
  final String selected;
  final ValueChanged<String> onSelected;
  final String placeholderKey;
  final bool smallLabel;
  final bool muted;
  final bool enabled;
  final bool caret;

  @override
  Widget build(BuildContext context) {
    final value = labelFor(choices, selected);
    return LayoutBuilder(
      builder: (context, box) => MenuAnchor(
        style: _menuStyle(box.maxWidth),
        menuChildren: [
          for (final choice in choices)
            MenuItemButton(
              style: _menuItemStyle(),
              onPressed: () => onSelected(choice.key),
              child: Text(choice.label),
            ),
        ],
        builder: (context, controller, _) => TapField(
          label: label,
          value: value,
          caret: caret,
          smallLabel: smallLabel,
          muted: muted,
          placeholder: selected == placeholderKey,
          onTap: enabled ? () => _toggle(controller) : null,
        ),
      ),
    );
  }
}

class MultiChoiceMenuField extends StatelessWidget {
  const MultiChoiceMenuField({
    super.key,
    required this.label,
    required this.choices,
    required this.selected,
    required this.onChanged,
    this.emptyLabel = 'None',
    this.smallLabel = false,
    this.muted = false,
    this.enabled = true,
    this.caret = true,
    this.error,
  });

  final String label;
  final List<Choice> choices;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;
  final String emptyLabel;
  final bool smallLabel;
  final bool muted;
  final bool enabled;
  final bool caret;
  final String? error;

  void _toggleKey(String key) {
    final next = selected.contains(key)
        ? [
            for (final item in selected)
              if (item != key) item,
          ]
        : [
            for (final choice in choices)
              if (choice.key == key || selected.contains(choice.key))
                choice.key,
          ];
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final labels = labelsFor(choices, selected);
    return LayoutBuilder(
      builder: (context, box) => MenuAnchor(
        style: _menuStyle(box.maxWidth),
        menuChildren: [
          for (final choice in choices)
            CheckboxMenuButton(
              style: _menuItemStyle(),
              value: selected.contains(choice.key),
              closeOnActivate: false,
              onChanged: (_) => _toggleKey(choice.key),
              child: Text(choice.label),
            ),
        ],
        builder: (context, controller, _) => TapField(
          label: label,
          value: labels.isEmpty ? emptyLabel : labels.join(', '),
          caret: caret,
          smallLabel: smallLabel,
          muted: muted,
          error: error,
          placeholder: labels.isEmpty,
          onTap: enabled ? () => _toggle(controller) : null,
        ),
      ),
    );
  }
}

class RecipeSearchField extends StatelessWidget {
  const RecipeSearchField({
    super.key,
    required this.controller,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsetsDirectional.only(start: 12),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSubmit(),
              style: MobileType.body.style(),
              cursorColor: AppColors.brand,
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: 'e.g. oats',
                hintStyle: MobileType.body.style(AppColors.textMuted),
              ),
            ),
          ),
          SizedBox.square(
            dimension: AppDimensions.touch,
            child: IconButton(
              onPressed: onSubmit,
              tooltip: 'Search',
              padding: EdgeInsets.zero,
              icon: const Icon(
                AppIcons.search,
                size: 18,
                color: AppColors.brand,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MealPlanCheckbox extends StatelessWidget {
  const MealPlanCheckbox({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(AppRadius.cell),
        child: SizedBox(
          height: AppDimensions.touch,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: value ? AppColors.brand : AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadius.cell),
                  border: Border.all(color: AppColors.borderStrong, width: 2),
                ),
              ),
              const SizedBox(width: MealPlanStyle.gap),
              Text(value ? '✓ $label' : label, style: MobileType.body.style()),
            ],
          ),
        ),
      ),
    );
  }
}

Future<DateTime?> showPlanDatePicker({
  required BuildContext context,
  required DateTime initialDate,
}) {
  final first = DateTime(2000);
  final last = DateTime(2100, 12, 31);
  final initial = initialDate.isBefore(first)
      ? first
      : initialDate.isAfter(last)
      ? last
      : initialDate;
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: first,
    lastDate: last,
    helpText: 'Start date',
    builder: (pickerContext, child) {
      final theme = Theme.of(pickerContext);
      return Theme(
        data: theme.copyWith(
          colorScheme: theme.colorScheme.copyWith(
            primary: AppColors.brand,
            onPrimary: AppColors.textOnBrand,
          ),
        ),
        child: child ?? const SizedBox.shrink(),
      );
    },
  );
}
