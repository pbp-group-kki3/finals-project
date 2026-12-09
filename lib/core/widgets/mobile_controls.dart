import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/mobile_tokens.dart';
import '../theme/mobile_type.dart';

class SpoonFeedBack extends StatelessWidget {
  const SpoonFeedBack({super.key, this.onPressed, this.onDark = false});
  final VoidCallback? onPressed;
  final bool onDark;
  @override
  Widget build(BuildContext context) {
    final color = onDark ? AppColors.textOnFeature : AppColors.brand;
    return TextButton.icon(
      onPressed: onPressed ?? () => Navigator.maybePop(context),
      icon: const Icon(AppIcons.back, size: 18),
      label: const Text('Back'),
      style: TextButton.styleFrom(
        foregroundColor: color,
        minimumSize: const Size(76, AppDimensions.touch),
        alignment: AlignmentDirectional.centerStart,
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: MobileType.control.style(color),
      ),
    );
  }
}

class SpoonFeedDestructiveButton extends StatelessWidget {
  const SpoonFeedDestructiveButton({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.destructiveFill,
      foregroundColor: AppColors.textOnBrand,
      minimumSize: const Size(0, 48),
    ),
    child: Text(label, textAlign: TextAlign.center),
  );
}

enum MobileFieldKind { text, password, search }

class SpoonFeedField extends StatelessWidget {
  const SpoonFeedField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.kind = MobileFieldKind.text,
    this.onChanged,
    this.onSubmitted,
  });
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final MobileFieldKind kind;
  final ValueChanged<String>? onChanged, onSubmitted;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(child: Text(label, style: MobileType.control.style())),
      const SizedBox(height: AppSpacing.iconGap),
      Semantics(
        label: label,
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          obscureText: kind == MobileFieldKind.password,
          enableSuggestions: kind != MobileFieldKind.password,
          autocorrect: kind != MobileFieldKind.password,
          textInputAction: kind == MobileFieldKind.search
              ? TextInputAction.search
              : null,
          style: MobileType.body.style(),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: kind == MobileFieldKind.search
                ? const Icon(AppIcons.search, size: AppDimensions.icon)
                : null,
          ),
        ),
      ),
    ],
  );
}

class SpoonFeedAvatar extends StatelessWidget {
  const SpoonFeedAvatar({
    super.key,
    this.image,
    this.initials = '',
    this.label,
    this.radius = 24,
  });
  final ImageProvider? image;
  final String initials;
  final String? label;
  final double radius;
  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: label ?? initials,
    child: ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        foregroundImage: image,
        backgroundColor: AppColors.brandLight,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.micro),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              initials,
              maxLines: 1,
              style: MobileType.titleBold.style(),
            ),
          ),
        ),
      ),
    ),
  );
}

class SpoonFeedImagePlaceholder extends StatelessWidget {
  const SpoonFeedImagePlaceholder({
    super.key,
    this.label = 'No image available',
  });
  final String label;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.bgSubtle,
      borderRadius: BorderRadius.circular(AppRadius.cell),
    ),
    child: LayoutBuilder(
      builder: (context, box) {
        final small =
            box.hasBoundedHeight &&
            box.maxHeight <
                2 * AppSpacing.inset +
                    AppDimensions.icon +
                    AppSpacing.micro +
                    MediaQuery.textScalerOf(context).scale(11) * 15 / 11;
        if (small) {
          return Semantics(
            label: label,
            child: const Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Icon(
                  AppIcons.image,
                  color: AppColors.textSecondary,
                  size: AppDimensions.icon,
                ),
              ),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.inset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                AppIcons.image,
                size: AppDimensions.icon,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: AppSpacing.micro),
              Flexible(
                fit: FlexFit.loose,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  maxLines: box.hasBoundedHeight ? 1 : null,
                  style: MobileType.secondary.style(AppColors.textSecondary),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// A bounded picture slot with consistent cropping and an accessible empty state.
class SpoonFeedImage extends StatelessWidget {
  const SpoonFeedImage({
    super.key,
    this.image,
    required this.label,
    this.aspectRatio = 4 / 3,
    this.placeholderIcon,
  }) : assert(aspectRatio > 0);
  final ImageProvider? image;
  final String label;
  final double aspectRatio;
  final IconData? placeholderIcon;

  @override
  Widget build(BuildContext context) {
    final placeholder = placeholderIcon == null
        ? SpoonFeedImagePlaceholder(label: label)
        : ColoredBox(
            color: AppColors.bgSubtle,
            child: Center(
              child: Icon(
                placeholderIcon,
                color: AppColors.textSecondary,
                semanticLabel: label,
              ),
            ),
          );
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.cell),
        child: image == null
            ? placeholder
            : Image(
                image: image!,
                fit: BoxFit.cover,
                semanticLabel: label,
                frameBuilder: (context, child, frame, loadedSynchronously) =>
                    frame == null ? placeholder : child,
                errorBuilder: (context, error, stackTrace) => placeholder,
              ),
      ),
    );
  }
}

/// A grouped navigation row. Wide actions move below the text on small parents.
class SpoonFeedNavigationRow extends StatelessWidget {
  const SpoonFeedNavigationRow({
    super.key,
    required this.title,
    required this.leading,
    required this.onTap,
    this.description,
    this.action,
  });
  final String title;
  final String? description;
  final IconData leading;
  final VoidCallback onTap;
  final Widget? action;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.inset),
      child: LayoutBuilder(
        builder: (context, box) {
          final stackAction =
              action != null &&
              box.maxWidth < MediaQuery.textScalerOf(context).scale(260);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(leading, size: AppDimensions.icon),
                  const SizedBox(width: AppSpacing.gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: MobileType.title.style()),
                        if (description != null)
                          Text(
                            description!,
                            style: MobileType.secondary.style(
                              AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.gap),
                  if (action == null)
                    const Icon(AppIcons.chevron, size: AppDimensions.icon)
                  else if (!stackAction)
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: box.maxWidth * .4),
                      child: action,
                    ),
                ],
              ),
              if (stackAction)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.gap),
                  child: action,
                ),
            ],
          );
        },
      ),
    ),
  );
}
