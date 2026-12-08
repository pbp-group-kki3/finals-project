import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/mobile_tokens.dart';
import '../theme/mobile_type.dart';
import 'mobile_actions.dart';

/// Use a builder so form validation and draft state can live inside the route.
Future<T?> showSpoonFeedDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showDialog<T>(
  context: context,
  barrierColor: const Color(0x66000000),
  builder: (dialogContext) => Theme(
    data: AppTheme.mobile,
    child: Builder(builder: builder),
  ),
);

class SpoonFeedDialog extends StatelessWidget {
  const SpoonFeedDialog({
    super.key,
    required this.title,
    this.description,
    this.content,
    required this.primary,
    this.secondary,
  });
  final String title;
  final String? description;
  final Widget? content;
  final MobileAction primary;
  final MobileAction? secondary;
  @override
  Widget build(BuildContext context) => Dialog(
    alignment: Alignment.center,
    insetPadding: const EdgeInsets.all(AppSpacing.margin),
    constraints: const BoxConstraints(maxWidth: AppDimensions.maxDialogWidth),
    backgroundColor: AppColors.bgSurface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: LayoutBuilder(
        builder: (context, box) {
          final fields = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Semantics(
                namesRoute: true,
                header: true,
                child: Text(title, style: MobileType.section.style()),
              ),
              if (description != null)
                Text(
                  description!,
                  style: MobileType.body.style(AppColors.textMuted),
                ),
              ?content,
            ],
          );
          final actions = SpoonFeedActionRow(
            primary: primary,
            secondary: secondary,
          );
          // When the keyboard leaves too little height even for the buttons, scroll
          // the whole surface. Otherwise keep actions visible while the body scrolls.
          if (box.maxHeight < MediaQuery.textScalerOf(context).scale(150)) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: [fields, actions],
              ),
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Flexible(child: SingleChildScrollView(child: fields)),
              actions,
            ],
          );
        },
      ),
    ),
  );
}

class SpoonFeedEmptyState extends StatelessWidget {
  const SpoonFeedEmptyState({
    super.key,
    required this.heading,
    required this.description,
    this.icon,
    this.primary,
    this.secondary,
  });
  final IconData? icon;
  final String heading, description;
  final MobileAction? primary, secondary;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.gap,
        children: [
          if (icon != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Icon(icon, color: AppColors.brand, size: 24),
            ),
          Text(heading, style: MobileType.section.style()),
          Text(
            description,
            style: MobileType.body.style(AppColors.textSecondary),
          ),
          ?primary,
          ?secondary,
        ],
      ),
    ),
  );
}

class SpoonFeedAuthenticationRequired extends StatelessWidget {
  const SpoonFeedAuthenticationRequired({
    super.key,
    required this.heading,
    required this.description,
    required this.onLogin,
    required this.onSignUp,
    this.icon,
  });
  final String heading, description;
  final IconData? icon;
  final VoidCallback onLogin, onSignUp;
  @override
  Widget build(BuildContext context) => SpoonFeedEmptyState(
    heading: heading,
    description: description,
    icon: icon,
    primary: MobileAction('Log in', onLogin),
    secondary: MobileAction(
      'Sign up',
      onSignUp,
      style: MobileActionStyle.secondary,
    ),
  );
}
