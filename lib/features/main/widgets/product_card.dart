import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../models/product.dart';
import '../../../core/widgets/mobile_actions.dart';
import 'product_actions.dart';
import 'product_chips.dart';
import 'product_photo.dart';
import 'score_strip.dart';

/// Product card from the Discover list (Figma "SF / Product Card v2").
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.inCompare,
    required this.onFavorite,
    required this.onCompare,
    required this.onDetails,
  });

  final Product product;
  final bool inCompare;
  final VoidCallback onFavorite, onCompare, onDetails;

  @override
  Widget build(BuildContext context) {
    final fit = product.preferenceFit;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        border: Border.all(color: AppColors.borderDefault),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 176,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: AppColors.bgSubtle,
                    child: ProductPhoto(imageUrl: product.imageUrl),
                  ),
                ),
                Positioned(
                  top: 7,
                  right: 7,
                  child: SpoonFeedCollectionButton.favorite(
                    selected: product.isFavorite,
                    label: favoriteLabel(
                      product.displayName,
                      product.isFavorite,
                    ),
                    onPressed: onFavorite,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MobileType.title.style(),
                ),
                if (product.brandAndQuantity.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    product.brandAndQuantity,
                    style: MobileType.metadata.style(AppColors.textSecondary),
                  ),
                ],
                const SizedBox(height: 8),
                ScoreStrip(product: product),
                if (product.tags.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ProductTags(tags: product.tags),
                ],
                if (fit != null) ...[
                  const SizedBox(height: 8),
                  PreferenceChip(fit: fit),
                ],
              ],
            ),
          ),
          Container(
            // 8 + 44 + 12 keeps the 36 high buttons where Figma puts them
            // while giving each one a full 44 tap area.
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.borderSubtle)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _FooterButton(
                    label: inCompare ? '✓ Added' : '+ Compare',
                    onTap: onCompare,
                    filled: false,
                    selected: inCompare,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: ProductDetailsButton(onPressed: onDetails)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProductDetailsButton extends StatelessWidget {
  const ProductDetailsButton({super.key, required this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) =>
      _FooterButton(label: 'Details', onTap: onPressed, filled: true);
}

class _FooterButton extends StatelessWidget {
  const _FooterButton({
    required this.label,
    required this.onTap,
    required this.filled,
    this.selected = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool filled, selected;

  @override
  Widget build(BuildContext context) {
    final textColor = filled ? AppColors.textOnBrand : AppColors.textBrand;
    final radius = BorderRadius.circular(10);
    return Semantics(
      button: true,
      label: label,
      enabled: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: SizedBox(
        // The pill is 36 high; the 44 tap area comes from the padding.
        height: AppDimensions.touch,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Material(
            color: onTap == null
                ? AppColors.textMuted
                : filled
                ? AppColors.brand
                : (selected ? AppColors.brandSubtle : AppColors.bgSurface),
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: filled
                  ? BorderSide.none
                  : const BorderSide(color: AppColors.borderBrand),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              // Darker green on a filled button, light green on an outlined one.
              hoverColor: filled
                  ? AppColors.brandHover.withValues(alpha: 0.35)
                  : AppColors.brandSubtle,
              splashColor: AppColors.brand.withValues(alpha: 0.12),
              child: Center(
                child: Text(label, style: MobileType.control.style(textColor)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
