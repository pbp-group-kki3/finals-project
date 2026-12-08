import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_feedback.dart';

/// Wraps profile routes with [AppTheme.mobile] so controls and inputs share
/// the core theme tokens without requiring global theme changes.
class SpoonFeedProfileTheme extends StatelessWidget {
  final Widget child;

  const SpoonFeedProfileTheme({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Theme(data: AppTheme.mobile, child: child);
  }
}

/// Bottom legal footer shown on root Guest and Profile screens.
class SpoonFeedFooter extends StatelessWidget {
  const SpoonFeedFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.inset),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Text(
        '© 2026 PBP Kelompok 3 KKI. Fakultas Ilmu Komputer, Universitas Indonesia.',
        style: MobileType.secondary.style(AppColors.textSecondary),
      ),
    );
  }
}

/// White surface card (`AppRadius.control`) used for single navigation rows,
/// saved items, categories, preferences summaries, and history entries.
class SpoonFeedListItem extends StatelessWidget {
  final String title;
  final String detail;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool selected;

  const SpoonFeedListItem({
    super.key,
    required this.title,
    required this.detail,
    this.onTap,
    this.trailing,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        side: selected
            ? const BorderSide(color: AppColors.borderBrand, width: 1.5)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.section),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: MobileType.control.style()),
                    const SizedBox(height: AppSpacing.gap),
                    Text(
                      detail,
                      style: MobileType.body.style(AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.section),
              trailing ??
                  const Icon(
                    AppIcons.chevron,
                    size: AppDimensions.icon,
                    color: AppColors.textSecondary,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Specification for a row inside [SpoonFeedGroupedMenuCard].
class SpoonFeedMenuEntry {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const SpoonFeedMenuEntry({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}

/// Grouped white menu card used on the authenticated Profile screen (`Your collection`
/// and `Preferences & settings`).
class SpoonFeedGroupedMenuCard extends StatelessWidget {
  final List<SpoonFeedMenuEntry> entries;

  const SpoonFeedGroupedMenuCard({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.control),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                indent: AppSpacing.inset,
                endIndent: AppSpacing.inset,
                color: AppColors.borderSubtle,
              ),
            InkWell(
              onTap: entries[i].onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppDimensions.touch),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.inset,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        entries[i].icon,
                        size: AppDimensions.icon,
                        color: AppColors.brand,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          entries[i].label,
                          style: MobileType.control.style(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(
                        AppIcons.chevron,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Soft red validation / error feedback card (`AppColors.dangerSubtle`).
class SpoonFeedDangerNotice extends StatelessWidget {
  final String message;

  const SpoonFeedDangerNotice({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.section),
      decoration: BoxDecoration(
        color: AppColors.dangerSubtle,
        borderRadius: BorderRadius.circular(AppRadius.cell),
      ),
      child: Text(message, style: MobileType.body.style(AppColors.danger)),
    );
  }
}

/// Labeled text/password input styled with [AppTheme.mobile] tokens.
class SpoonFeedTextField extends StatelessWidget {
  final String label;
  final String placeholder;
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType? keyboardType;
  final Widget? suffixIcon;
  final String? errorText;
  final String? helperText;
  final bool compactLabel;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const SpoonFeedTextField({
    super.key,
    required this.label,
    required this.placeholder,
    required this.controller,
    this.obscureText = false,
    this.keyboardType,
    this.suffixIcon,
    this.errorText,
    this.helperText,
    this.compactLabel = false,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = (compactLabel
            ? MobileType.metadataStrong
            : MobileType.control)
        .style();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: Text(label, style: labelStyle)),
        const SizedBox(height: AppSpacing.gap),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            enableSuggestions: !obscureText,
            autocorrect: !obscureText,
            keyboardType: keyboardType,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            style: MobileType.body.style(),
            decoration: InputDecoration(
              hintText: placeholder,
              hintStyle: MobileType.body.style(AppColors.textTertiary),
              errorText: errorText,
              filled: true,
              fillColor: AppColors.bgSurface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.section,
                vertical: 14,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.control),
                borderSide: const BorderSide(
                  color: AppColors.borderDefault,
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.control),
                borderSide: const BorderSide(
                  color: AppColors.borderBrand,
                  width: 2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.control),
                borderSide: const BorderSide(
                  color: AppColors.danger,
                  width: 1.5,
                ),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.control),
                borderSide: const BorderSide(
                  color: AppColors.danger,
                  width: 2,
                ),
              ),
              suffixIcon: suffixIcon,
            ),
          ),
        ),
        if (helperText != null) ...[
          const SizedBox(height: AppSpacing.gap),
          Text(helperText!, style: MobileType.secondary.style(AppColors.textMuted)),
        ],
      ],
    );
  }
}

/// Labeled read-only picker box (Date of birth, Profile picture).
class SpoonFeedPickerField extends StatelessWidget {
  final String label;
  final String valueText;
  final bool isPlaceholder;
  final VoidCallback onTap;
  final IconData? leadingIcon;
  final bool centerLabel;

  const SpoonFeedPickerField({
    super.key,
    required this.label,
    required this.valueText,
    required this.onTap,
    this.isPlaceholder = false,
    this.leadingIcon,
    this.centerLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: centerLabel
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          textAlign: centerLabel ? TextAlign.center : TextAlign.start,
          style: MobileType.metadataStrong.style(),
        ),
        const SizedBox(height: AppSpacing.gap),
        Material(
          color: AppColors.bgSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
            side: const BorderSide(color: AppColors.borderDefault, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.section,
                ),
                child: Row(
                  children: [
                    if (leadingIcon != null) ...[
                      Icon(
                        leadingIcon,
                        size: AppDimensions.icon,
                        color: AppColors.textTertiary,
                      ),
                      const SizedBox(width: AppSpacing.gap),
                    ],
                    Expanded(
                      child: Text(
                        valueText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MobileType.body.style(
                          isPlaceholder
                              ? AppColors.textTertiary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Anchored bottom bar with vertically stacked [MobileAction] buttons used in
/// Authentication flows (Login, Sign up Step 1, Account validation, Account created).
class SpoonFeedStackedActions extends StatelessWidget {
  final MobileAction primary;
  final MobileAction? secondary;

  const SpoonFeedStackedActions({
    super.key,
    required this.primary,
    this.secondary,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.bgCanvas,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.margin,
            AppSpacing.gap,
            AppSpacing.margin,
            AppSpacing.section + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppDimensions.maxActionWidth,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.micro,
                children: [primary, ?secondary],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three-step progress indicator (`STEP X OF 3`) used in [RegisterPage].
class SpoonFeedStepProgress extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const SpoonFeedStepProgress({
    super.key,
    required this.currentStep,
    this.totalSteps = 3,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'STEP $currentStep OF $totalSteps',
          style: MobileType.eyebrow.style(AppColors.textBrand),
        ),
        const SizedBox(height: AppSpacing.iconGap),
        Row(
          spacing: AppSpacing.iconGap,
          children: [
            for (var i = 1; i <= totalSteps; i++)
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= currentStep
                        ? AppColors.brand
                        : AppColors.bgMuted,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Soft red outlined button used for `Delete account` on [AccountSettingsPage].
class SpoonFeedDangerSubtleButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const SpoonFeedDangerSubtleButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.dangerSubtle,
          foregroundColor: AppColors.danger,
          disabledBackgroundColor: AppColors.bgSubtle,
          disabledForegroundColor: AppColors.textMuted,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: AppColors.borderDefault, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          textStyle: MobileType.control.style(AppColors.danger),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

/// Reusable confirmation dialog backed by [showSpoonFeedDialog] and [SpoonFeedDialog].
Future<bool> showSpoonFeedConfirmDialog(
  BuildContext context, {
  required String title,
  required String description,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool isDanger = true,
}) async {
  final result = await showSpoonFeedDialog<bool>(
    context,
    builder: (dialogContext) => SpoonFeedDialog(
      title: title,
      description: description,
      secondary: MobileAction(
        cancelLabel,
        () => Navigator.of(dialogContext).pop(false),
        style: MobileActionStyle.secondary,
      ),
      primary: MobileAction(
        confirmLabel,
        () => Navigator.of(dialogContext).pop(true),
        style: isDanger
            ? MobileActionStyle.destructive
            : MobileActionStyle.primary,
      ),
    ),
  );
  return result == true;
}

/// Displays a consistent SpoonFeed snackbar feedback message.
void showSpoonFeedSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: MobileType.body.style(AppColors.textOnBrand),
      ),
      backgroundColor: isError ? AppColors.danger : AppColors.bgFeature,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
    ),
  );
}
