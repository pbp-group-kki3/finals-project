import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/spoonfed_theme.dart';

/// Dark-green top bar (`#1F3527`, 78px tall) from Figma's `Mobile / Header`.
/// Displays the SpoonFeed SVG logo on the left and, on sub-screens, the
/// circular white back button on the right.
class SpoonFeedHeader extends StatelessWidget {
  final bool showBackButton;
  final VoidCallback? onBack;
  final Widget? trailing;

  const SpoonFeedHeader({
    super.key,
    this.showBackButton = false,
    this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(top: topInset),
      decoration: const BoxDecoration(
        color: SpoonFeedColors.bgFeature,
      ),
      child: SizedBox(
        height: SpoonFeedMetrics.headerHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: SpoonFeedMetrics.spaceXl),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // SpoonFeed brand wordmark & spoons logo copied from midterm-project.
              SvgPicture.asset(
                'assets/images/logo.svg',
                width: 189.51,
                height: 51.15,
                fit: BoxFit.contain,
              ),
              if (showBackButton)
                Material(
                  color: SpoonFeedColors.bgSurface,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onBack ?? () => Navigator.of(context).maybePop(),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Center(
                        child: SvgPicture.asset(
                          'assets/icons/arrow_left.svg',
                          width: 20,
                          height: 20,
                        ),
                      ),
                    ),
                  ),
                )
              else
                ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared bottom navigation bar matching the Figma design (`Discover`, `Meals`,
/// `Blog`, `Profile`). Used on pushed profile sub-screens so users can jump
/// directly back to a root tab or pop back smoothly.
class SpoonFeedBottomNav extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int>? onDestinationSelected;

  const SpoonFeedBottomNav({
    super.key,
    this.activeIndex = 3,
    this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: SpoonFeedColors.bgSurface,
        border: Border(
          top: BorderSide(color: SpoonFeedColors.borderDefault, width: 1),
        ),
      ),
      padding: EdgeInsets.only(
        left: 11,
        right: 11,
        top: 8,
        bottom: 8 + MediaQuery.of(context).padding.bottom,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavItem(
            iconAsset: 'assets/icons/home.svg',
            label: 'Discover',
            isActive: activeIndex == 0,
            onTap: () => _handleTap(context, 0),
          ),
          _NavItem(
            iconAsset: 'assets/icons/chart.svg',
            label: 'Meals',
            isActive: activeIndex == 1,
            onTap: () => _handleTap(context, 1),
          ),
          _NavItem(
            iconAsset: 'assets/icons/saved.svg',
            label: 'Blog',
            isActive: activeIndex == 2,
            onTap: () => _handleTap(context, 2),
          ),
          _NavItem(
            iconAsset: 'assets/icons/user.svg',
            label: 'Profile',
            isActive: activeIndex == 3,
            onTap: () => _handleTap(context, 3),
          ),
        ],
      ),
    );
  }

  void _handleTap(BuildContext context, int index) {
    if (onDestinationSelected != null) {
      onDestinationSelected!(index);
      return;
    }
    // On pushed profile sub-screens, return to the root shell.
    if (index == 3) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }
}

class _NavItem extends StatelessWidget {
  final String iconAsset;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.iconAsset,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = SpoonFeedColors.textBrand;
    final inactiveColor = SpoonFeedColors.textSecondary;
    return InkWell(
      borderRadius: BorderRadius.circular(SpoonFeedMetrics.radiusMd),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minWidth: 76, minHeight: 56),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        decoration: BoxDecoration(
          color: isActive ? SpoonFeedColors.bgBrandSubtle : Colors.transparent,
          borderRadius: BorderRadius.circular(SpoonFeedMetrics.radiusMd),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              iconAsset,
              width: 20,
              height: 20,
              colorFilter: ColorFilter.mode(
                isActive ? activeColor : inactiveColor,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: SpoonFeedTextStyles.caption.copyWith(
                color: isActive ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen layout wrapper used by all pushed Profile sub-screens
/// (MB27, MB29–MB35), pairing `SpoonFeedHeader` + cream canvas scroll body +
/// `SpoonFeedBottomNav`.
class SpoonFeedSubScreenScaffold extends StatelessWidget {
  final List<Widget> children;
  final bool showBackButton;
  final VoidCallback? onBack;

  const SpoonFeedSubScreenScaffold({
    super.key,
    required this.children,
    this.showBackButton = true,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SpoonFeedColors.bgCanvas,
      body: Column(
        children: [
          SpoonFeedHeader(
            showBackButton: showBackButton,
            onBack: onBack,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(SpoonFeedMetrics.spaceXl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
          const SpoonFeedBottomNav(activeIndex: 3),
        ],
      ),
    );
  }
}

/// White list-item card with a bold title, secondary description, and Figma
/// right chevron (`Mobile / List item` across MB27, MB28, MB31).
class SpoonFeedListItem extends StatelessWidget {
  final String title;
  final String detail;
  final VoidCallback? onTap;
  final Widget? trailing;

  const SpoonFeedListItem({
    super.key,
    required this.title,
    required this.detail,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SpoonFeedColors.bgSurface,
      borderRadius: BorderRadius.circular(SpoonFeedMetrics.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SpoonFeedMetrics.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(SpoonFeedMetrics.spaceLg),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: SpoonFeedTextStyles.title),
                    const SizedBox(height: SpoonFeedMetrics.spaceSm),
                    Text(detail, style: SpoonFeedTextStyles.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: SpoonFeedMetrics.spaceLg),
              trailing ??
                  SvgPicture.asset(
                    'assets/icons/chevron_right.svg',
                    width: 20,
                    height: 20,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

enum SpoonFeedButtonVariant { primary, secondary, danger }

/// Standard 48px-tall pill/rounded button matching Figma (`Save changes`,
/// `Cancel`, `Remove photo`, `Delete account`, `Clear history`, etc.).
class SpoonFeedButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final SpoonFeedButtonVariant variant;
  final bool isLoading;

  const SpoonFeedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = SpoonFeedButtonVariant.primary,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color background;
    final Color foreground;
    final BorderSide side;

    switch (variant) {
      case SpoonFeedButtonVariant.primary:
        background = SpoonFeedColors.bgBrand;
        foreground = SpoonFeedColors.textOnBrand;
        side = BorderSide.none;
        break;
      case SpoonFeedButtonVariant.secondary:
        background = SpoonFeedColors.bgSubtle;
        foreground = SpoonFeedColors.textPrimary;
        side = const BorderSide(
          color: SpoonFeedColors.borderDefault,
          width: 1.5,
        );
        break;
      case SpoonFeedButtonVariant.danger:
        background = SpoonFeedColors.bgDanger;
        foreground = SpoonFeedColors.textOnBrand;
        side = BorderSide.none;
        break;
    }

    return SizedBox(
      width: double.infinity,
      height: SpoonFeedMetrics.buttonHeight,
      child: TextButton(
        onPressed: isLoading ? null : onPressed,
        style: TextButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: background.withValues(alpha: 0.65),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SpoonFeedMetrics.radiusMd),
            side: side,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: SpoonFeedMetrics.spaceLg,
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(foreground),
                ),
              )
            : Text(
                label,
                style: SpoonFeedTextStyles.buttonLabel.copyWith(
                  color: foreground,
                ),
              ),
      ),
    );
  }
}

/// Labeled text input matching Figma's 48px white bordered box (MB29, MB30, MB32).
class SpoonFeedTextField extends StatelessWidget {
  final String label;
  final String placeholder;
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType? keyboardType;
  final Widget? suffixIcon;
  final String? errorText;

  const SpoonFeedTextField({
    super.key,
    required this.label,
    required this.placeholder,
    required this.controller,
    this.obscureText = false,
    this.keyboardType,
    this.suffixIcon,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: SpoonFeedTextStyles.inputLabel),
        const SizedBox(height: SpoonFeedMetrics.spaceSm),
        Container(
          height: SpoonFeedMetrics.inputHeight,
          decoration: BoxDecoration(
            color: SpoonFeedColors.bgSurface,
            borderRadius: BorderRadius.circular(SpoonFeedMetrics.radiusMd),
            border: Border.all(
              color: errorText != null
                  ? SpoonFeedColors.bgDanger
                  : SpoonFeedColors.borderDefault,
              width: 1.5,
            ),
          ),
          alignment: Alignment.centerLeft,
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            keyboardType: keyboardType,
            style: SpoonFeedTextStyles.inputText,
            decoration: InputDecoration(
              hintText: placeholder,
              hintStyle: SpoonFeedTextStyles.inputPlaceholder,
              border: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: SpoonFeedMetrics.spaceLg,
                vertical: 12,
              ),
              suffixIcon: suffixIcon,
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Text(
            errorText!,
            style: SpoonFeedTextStyles.caption.copyWith(
              color: SpoonFeedColors.textDanger,
            ),
          ),
        ],
      ],
    );
  }
}

/// Tappable picker field matching Figma's white bordered box for Date of birth,
/// Profile picture, Diet, and Allergies (MB29, MB30).
class SpoonFeedPickerField extends StatelessWidget {
  final String label;
  final String valueText;
  final bool isPlaceholder;
  final VoidCallback onTap;

  const SpoonFeedPickerField({
    super.key,
    required this.label,
    required this.valueText,
    required this.onTap,
    this.isPlaceholder = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: SpoonFeedTextStyles.inputLabel),
        const SizedBox(height: SpoonFeedMetrics.spaceSm),
        Material(
          color: SpoonFeedColors.bgSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SpoonFeedMetrics.radiusMd),
            side: const BorderSide(
              color: SpoonFeedColors.borderDefault,
              width: 1.5,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(SpoonFeedMetrics.radiusMd),
            child: Container(
              height: SpoonFeedMetrics.inputHeight,
              padding: const EdgeInsets.symmetric(
                horizontal: SpoonFeedMetrics.spaceLg,
              ),
              alignment: Alignment.centerLeft,
              child: Text(
                valueText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: isPlaceholder
                    ? SpoonFeedTextStyles.inputPlaceholder
                    : SpoonFeedTextStyles.inputText,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Soft red notice box (`#FDECEC` / `#DC2626`) used on destructive/error states
/// such as Delete Account (MB33) and inline API feedback.
class SpoonFeedDangerNotice extends StatelessWidget {
  final String message;

  const SpoonFeedDangerNotice({
    super.key,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SpoonFeedMetrics.spaceLg),
      decoration: BoxDecoration(
        color: SpoonFeedColors.bgDangerSubtle,
        borderRadius: BorderRadius.circular(SpoonFeedMetrics.radiusMd),
      ),
      child: Text(
        message,
        style: SpoonFeedTextStyles.bodySmall.copyWith(
          color: SpoonFeedColors.textDanger,
        ),
      ),
    );
  }
}

/// Reusable confirmation dialog matching SpoonFeed's card styling for Log out,
/// Remove photo, and Remove item actions.
Future<bool> showSpoonFeedConfirmDialog(
  BuildContext context, {
  required String title,
  required String description,
  required String confirmLabel,
  bool isDanger = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: SpoonFeedColors.bgSurface,
      title: Text(title, style: SpoonFeedTextStyles.headingH3),
      content: Text(description, style: SpoonFeedTextStyles.bodySmall),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(
            'Cancel',
            style: SpoonFeedTextStyles.buttonLabel.copyWith(
              color: SpoonFeedColors.textSecondary,
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(
            backgroundColor:
                isDanger ? SpoonFeedColors.bgDanger : SpoonFeedColors.bgBrand,
            foregroundColor: SpoonFeedColors.textOnBrand,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SpoonFeedMetrics.radiusSm),
            ),
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}

/// Displays a consistent SpoonFeed toast/snackbar feedback message.
void showSpoonFeedSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor:
          isError ? SpoonFeedColors.bgDanger : SpoonFeedColors.bgFeature,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SpoonFeedMetrics.radiusMd),
      ),
    ),
  );
}
