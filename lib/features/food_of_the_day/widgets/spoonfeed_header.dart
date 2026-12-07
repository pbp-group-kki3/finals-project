import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/theme/app_colors.dart';

/// Custom SpoonFeed mobile header matching Figma `Mobile / Header` + circular Back button.
class SpoonFeedHeader extends StatelessWidget implements PreferredSizeWidget {
  final bool showBackButton;
  final VoidCallback? onBack;

  const SpoonFeedHeader({
    super.key,
    this.showBackButton = true,
    this.onBack,
  });

  @override
  Size get preferredSize => const Size.fromHeight(78);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bgFeature,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 78,
          width: double.infinity,
          child: Stack(
            children: [
              Positioned(
                left: 24,
                top: 15,
                child: SvgPicture.asset(
                  'assets/images/logo.svg',
                  height: 46,
                  semanticsLabel: 'SpoonFeed',
                ),
              ),
              if (showBackButton)
                Positioned(
                  right: 20,
                  top: 15,
                  child: Material(
                    color: AppColors.bgSurface,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onBack ?? () => Navigator.of(context).maybePop(),
                      child: const SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(
                          Icons.arrow_back,
                          size: 20,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
