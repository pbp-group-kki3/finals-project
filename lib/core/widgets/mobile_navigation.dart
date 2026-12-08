import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_colors.dart';
import '../theme/mobile_tokens.dart';
import '../theme/mobile_type.dart';

const spoonFeedLogoAsset = 'assets/images/logo.svg';

class SpoonFeedHeader extends StatelessWidget {
  const SpoonFeedHeader({super.key});
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.brand,
    child: SafeArea(
      bottom: false,
      child: SizedBox(
        width: double.infinity,
        height: AppDimensions.header,
        child: Center(
          child: SizedBox(
            width: AppDimensions.logoWidth,
            height: AppDimensions.logoHeight,
            child: SvgPicture.asset(
              spoonFeedLogoAsset,
              semanticsLabel: 'SpoonFeed',
            ),
          ),
        ),
      ),
    ),
  );
}

enum PrimaryDestination {
  discovery('Discovery', AppIcons.discovery),
  mealPlan('Meal Plan', AppIcons.mealPlan),
  blog('Blog', AppIcons.blog),
  profile('Profile', AppIcons.profile);

  const PrimaryDestination(this.label, this.icon);
  final String label;
  final IconData icon;
}

class SpoonFeedFloatingNavBar extends StatelessWidget {
  const SpoonFeedFloatingNavBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });
  final PrimaryDestination selected;
  final ValueChanged<PrimaryDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final height = math.max(
      AppDimensions.navHeight,
      AppDimensions.icon +
          AppSpacing.micro +
          scaler.scale(12) * 16 / 12 +
          2 * AppDimensions.navInset +
          8,
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppDimensions.maxNavWidth),
      child: SizedBox(
        height: height,
        child: Material(
          color: AppColors.brand,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.navInset),
            child: LayoutBuilder(
              builder: (context, box) {
                final width = box.maxWidth / PrimaryDestination.values.length;
                return Stack(
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: selected.index.toDouble()),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : AppMotion.navigation,
                      curve: AppMotion.navigationCurve,
                      builder: (context, position, indicator) =>
                          PositionedDirectional(
                            start:
                                position.clamp(
                                  0,
                                  PrimaryDestination.values.length - 1,
                                ) *
                                width,
                            top: 0,
                            bottom: 0,
                            width: width,
                            child: indicator!,
                          ),
                      child: const DecoratedBox(
                        key: ValueKey('navigation-indicator'),
                        decoration: ShapeDecoration(
                          color: AppColors.accent,
                          shape: StadiumBorder(),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (final tab in PrimaryDestination.values)
                          Expanded(child: _tab(tab, width, scaler)),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(PrimaryDestination tab, double width, TextScaler scaler) {
    final active = selected == tab;
    final color = active ? AppColors.navSelected : AppColors.navUnselected;
    final style = (active ? MobileType.control : MobileType.navigation).style(
      color,
    );
    // Keep the full accessible name if narrow cells or large type need icon-only tabs.
    final measure = TextPainter(
      text: TextSpan(text: tab.label, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final fits = measure.width <= width - 2;
    measure.dispose();
    return Semantics(
      button: true,
      selected: active,
      label: tab.label,
      child: Tooltip(
        message: tab.label,
        excludeFromSemantics: true,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => onSelected(tab),
          child: ExcludeSemantics(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Icon(tab.icon, size: AppDimensions.icon, color: color),
                ),
                if (fits) ...[
                  const SizedBox(height: AppSpacing.micro),
                  Text(tab.label, style: style, maxLines: 1),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
