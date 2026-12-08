import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_type.dart';

/// Front photo from Open Food Facts. The pack is always shown whole (contain),
/// and a text placeholder fills the slot while loading or when there is no image.
class ProductPhoto extends StatelessWidget {
  const ProductPhoto({
    super.key,
    required this.imageUrl,
    this.hint,
    this.padding = EdgeInsets.zero,
  });

  final String imageUrl;

  // Second placeholder line, used on the detail page.
  final String? hint;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) return _placeholder();
    return Padding(
      padding: padding,
      child: Image.network(
        imageUrl,
        fit: BoxFit.contain,
        width: double.infinity,
        height: double.infinity,
        // Keep the placeholder visible until the first frame arrives.
        frameBuilder: (context, child, frame, loadedSync) =>
            (frame == null && !loadedSync) ? _placeholder() : child,
        errorBuilder: (context, error, stack) => _placeholder(),
      ),
    );
  }

  Widget _placeholder() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Front photo (Open Food Facts)',
          textAlign: TextAlign.center,
          style: hint == null
              ? MobileType.metadata.style(AppColors.textTertiary)
              : MobileType.control.style(AppColors.textSecondary),
        ),
        if (hint != null) ...[
          const SizedBox(height: 4),
          Text(hint!, style: MobileType.metadata.style(AppColors.textTertiary)),
        ],
      ],
    ),
  );
}
