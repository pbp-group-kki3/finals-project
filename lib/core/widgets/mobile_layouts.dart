import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_colors.dart';
import '../theme/mobile_tokens.dart';
import '../theme/mobile_type.dart';
import '../responsive/responsive_layout.dart';
import 'mobile_controls.dart';
import 'mobile_navigation.dart';

class SpoonFeedPrimaryLayout extends StatelessWidget {
  const SpoonFeedPrimaryLayout({
    super.key,
    required this.child,
    required this.selected,
    required this.onSelected,
  });
  final Widget child;
  final PrimaryDestination selected;
  final ValueChanged<PrimaryDestination> onSelected;
  @override
  Widget build(BuildContext context) => Scaffold(
    extendBody: true,
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SpoonFeedHeader(),
        Expanded(
          child: Builder(
            builder: (inner) => MediaQuery.removePadding(
              context: inner,
              removeTop: true,
              child: child,
            ),
          ),
        ),
      ],
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.margin,
          0,
          AppSpacing.margin,
          AppSpacing.margin,
        ),
        child: Align(
          heightFactor: 1,
          child: SpoonFeedFloatingNavBar(
            selected: selected,
            onSelected: onSelected,
          ),
        ),
      ),
    ),
  );
}

class SpoonFeedSecondaryLayout extends StatelessWidget {
  const SpoonFeedSecondaryLayout({
    super.key,
    required this.title,
    required this.child,
    this.action,
    this.titleAction,
    this.metadata,
    this.onBack,
    this.compact = false,
  });
  final String title;
  final bool compact;

  /// Supply a scrollable body for content longer than the viewport.
  final Widget child;
  final Widget? action;
  final Widget? titleAction;
  final String? metadata;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final gutter = AppBreakpoint.fromWidth(box.maxWidth).gutter;
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(gutter, AppSpacing.backTop, gutter, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SpoonFeedBack(onPressed: onBack),
                ),
                SizedBox(height: compact ? AppSpacing.gap : AppSpacing.inset),
                Row(
                  spacing: AppSpacing.gap,
                  children: [
                    Expanded(
                      child: Text(title, style: MobileType.page.style()),
                    ),
                    ?titleAction,
                  ],
                ),
                if (metadata != null) ...[
                  const SizedBox(height: AppSpacing.micro),
                  Text(
                    metadata!,
                    style: MobileType.metadata.style(AppColors.textSecondary),
                  ),
                ],
                SizedBox(height: compact ? AppSpacing.gap : AppSpacing.section),
                Expanded(child: child),
                if (action != null)
                  Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: compact ? AppSpacing.section : AppSpacing.margin,
                    ),
                    child: Align(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: AppDimensions.maxActionWidth,
                        ),
                        child: action,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class SpoonFeedAuthLayout extends StatelessWidget {
  const SpoonFeedAuthLayout({
    super.key,
    required this.child,
    this.supportingText,
    this.onBack,
  });
  final Widget child;
  final String? supportingText;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final gutter = AppBreakpoint.fromWidth(box.maxWidth).gutter;
      return Scaffold(
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: AppColors.bgFeature,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      gutter,
                      AppSpacing.backTop,
                      gutter,
                      AppSpacing.section,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SpoonFeedBack(onPressed: onBack, onDark: true),
                        const SizedBox(height: 1),
                        SvgPicture.asset(
                          spoonFeedLogoAsset,
                          width: 135,
                          semanticsLabel: 'SpoonFeed',
                        ),
                        if (supportingText != null) ...[
                          const SizedBox(height: AppSpacing.gap),
                          Text(
                            supportingText!,
                            style: MobileType.editorialDisplay.style(
                              AppColors.textOnFeature,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: gutter,
                    vertical: AppSpacing.margin,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppDimensions.maxFormWidth,
                      ),
                      child: SizedBox(width: double.infinity, child: child),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
