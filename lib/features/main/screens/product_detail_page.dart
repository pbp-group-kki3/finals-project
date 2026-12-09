import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../models/product.dart';
import '../models/product_detail.dart';
import '../providers/discover_provider.dart';
import '../services/product_service.dart';
import '../widgets/back_bar.dart';
import '../widgets/discover_states.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../widgets/info_panel.dart';
import '../widgets/product_actions.dart';
import '../widgets/product_card.dart';
import '../widgets/product_chips.dart';
import '../widgets/product_photo.dart';
import '../widgets/score_strip.dart';

/// Product page: grade breakdown, nutrition, ingredients and better alternatives.
/// The card data in [summary] shows right away while the full details load.
class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({
    super.key,
    required this.summary,
    required this.actions,
  });

  final Product summary;
  final ProductActions actions;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  ProductDetail? _detail;
  bool _loading = true;
  ProductFailure? _failure;
  String? _error;
  late bool _saved = widget.summary.isFavorite;

  // Heart changes on alternative cards, which are not tracked by the provider.
  final Map<String, bool> _altSaved = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failure = null;
    });
    final result = await context.read<DiscoverProvider>().fetchDetail(
      widget.summary.barcode,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result.success) {
        _detail = result.data;
        _saved = result.data!.product.isFavorite;
      } else {
        _failure = result.failure;
        _error = result.message;
      }
    });
  }

  Product get _product =>
      (_detail?.product ?? widget.summary).copyWith(isFavorite: _saved);

  Future<void> _toggleSaved() async {
    final before = _saved;
    // Flip the heart immediately; it goes back if the server refuses.
    setState(() => _saved = !before);
    final result = await widget.actions.favorite(
      context,
      _product.copyWith(isFavorite: before),
    );
    if (!mounted) return;
    setState(() => _saved = result ?? before);
  }

  Future<void> _toggleAlternative(Product product) async {
    final before = _altSaved[product.barcode] ?? product.isFavorite;
    setState(() => _altSaved[product.barcode] = !before);
    final result = await widget.actions.favorite(
      context,
      product.copyWith(isFavorite: before),
    );
    if (!mounted) return;
    setState(() => _altSaved[product.barcode] = result ?? before);
  }

  void _openAlternative(Product product) {
    final provider = context.read<DiscoverProvider>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<DiscoverProvider>.value(
          value: provider,
          child: ProductDetailPage(summary: product, actions: widget.actions),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.mobile,
      child: Scaffold(
        backgroundColor: AppColors.bgCanvas,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BackBar(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.margin,
                    8,
                    AppSpacing.margin,
                    36,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppDimensions.maxActionWidth,
                      ),
                      child: _body(),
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

  Widget _body() {
    final product = _product;
    final detail = _detail;
    final provider = context.watch<DiscoverProvider>();

    if (_failure == ProductFailure.notFound) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Product not found', style: MobileType.page.style()),
          const SizedBox(height: 8),
          Text(
            _error ?? 'This product is not in Open Food Facts.',
            style: MobileType.body.style(AppColors.textSecondary),
          ),
        ],
      );
    }

    return ProductDetailBody(
      product: product,
      detail: detail,
      inCompare: provider.isInCompare(product.barcode),
      onFavorite: _toggleSaved,
      onCompare: () => widget.actions.compare(context, product),
      pending: _loading
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.brand,
                  semanticsLabel: 'Loading product details',
                ),
              ),
            )
          : detail == null
          ? LoadFailedView(message: _error, onRetry: _load)
          : null,
      alternativeBuilder: (alt) => ProductCard(
        product: alt.copyWith(
          isFavorite: _altSaved[alt.barcode] ?? alt.isFavorite,
        ),
        inCompare: provider.isInCompare(alt.barcode),
        onFavorite: () => _toggleAlternative(alt),
        onCompare: () => widget.actions.compare(context, alt),
        onDetails: () => _openAlternative(alt),
      ),
    );
  }
}

/// Discovery's product content, embeddable without its route or network loader.
class ProductDetailBody extends StatelessWidget {
  const ProductDetailBody({
    super.key,
    required this.product,
    required this.detail,
    required this.inCompare,
    this.onFavorite,
    this.onCompare,
    this.pending,
    this.alternativeBuilder,
    this.originLabel = 'Discover',
    this.sourceLabel,
  });
  final Product product;
  final ProductDetail? detail;
  final bool inCompare;
  final VoidCallback? onFavorite, onCompare;
  final Widget? pending;
  final Widget Function(Product)? alternativeBuilder;
  final String originLabel;
  final String? sourceLabel;

  @override
  Widget build(BuildContext context) {
    final fit = product.preferenceFit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title with the "Discover / product" breadcrumb under it, beside the
        // 44 high heart button (Figma 1302:15918).
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.displayName, style: MobileType.page.style()),
                  _Breadcrumb(
                    name: product.displayName,
                    originLabel: originLabel,
                  ),
                ],
              ),
            ),
            SpoonFeedCollectionButton.favorite(
              selected: product.isFavorite,
              label: favoriteLabel(product.displayName, product.isFavorite),
              onPressed: onFavorite,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 184,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            border: Border.all(color: AppColors.borderSubtle),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: ProductPhoto(
            imageUrl: product.imageUrl,
            hint: 'Shown whole, never cropped',
            padding: const EdgeInsets.all(8),
          ),
        ),
        const SizedBox(height: 12),
        _meta(product),
        if (product.tags.isNotEmpty) ...[
          const SizedBox(height: 12),
          ProductTags(tags: product.tags),
        ],
        const SizedBox(height: 12),
        ScoreStrip(product: product),
        if (fit != null) ...[
          const SizedBox(height: 12),
          PreferenceChip(fit: fit),
        ],
        const SizedBox(height: 12),
        _CompareButton(selected: inCompare, onTap: onCompare),
        const SizedBox(height: 8),
        ?pending,
        if (detail case final loaded?) ..._panels(loaded),
      ],
    );
  }

  Widget _meta(Product product) {
    final style = MobileType.body.style(AppColors.textSecondary);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 4,
      children: [
        if (product.brand.isNotEmpty) Text(product.brand, style: style),
        if (product.brand.isNotEmpty)
          Container(
            width: 1,
            height: 12,
            color: AppColors.textSecondary.withValues(alpha: 0.45),
          ),
        Text(
          product.barcode.isEmpty
              ? 'Barcode unavailable'
              : 'Barcode ${product.barcode}',
          style: style,
        ),
      ],
    );
  }

  List<Widget> _panels(ProductDetail detail) {
    final product = detail.product;
    final environment = detail.gradeBreakdown.where(
      (row) => row.label.startsWith('Environment'),
    );
    final envPoints = environment.isEmpty ? null : environment.first.points;
    final score = product.score;

    return [
      InfoPanel(
        title: 'How the grade is built',
        gap: 12,
        children: [
          Row(
            children: [
              Text('Grade ${product.grade}', style: MobileType.control.style()),
              Container(
                width: 1,
                height: 12,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                color: AppColors.textSecondary.withValues(alpha: 0.45),
              ),
              Text(
                score == null
                    ? 'Score not available'
                    : '${score.round()} out of 100',
                style: MobileType.body.style(AppColors.textSecondary),
              ),
            ],
          ),
          for (final row in detail.gradeBreakdown)
            GradeBar(
              label: _barLabel(row.label),
              points: row.points,
              tone: row.tone,
            ),
        ],
      ),
      const SizedBox(height: 8),
      InfoPanel(
        title: 'Nutrition per ${detail.nutritionUnit}',
        children: [
          if (detail.nutrition.isEmpty)
            Text(
              'Not available',
              style: MobileType.body.style(AppColors.textSecondary),
            ),
          for (final row in detail.nutrition)
            PanelRow(label: row.label, value: row.value, lowLevel: row.good),
          Text(
            'Green dot: low level, from Open Food Facts nutrient levels',
            style: MobileType.metadata.style(AppColors.textTertiary),
          ),
        ],
      ),
      const SizedBox(height: 8),
      InfoPanel(
        title: 'Ingredients and allergens',
        verticalPadding: 10,
        children: [
          Text(
            // The API breaks the list over several lines; show it as one paragraph.
            detail.ingredients?.replaceAll(RegExp(r'\s*\n\s*'), ' ') ??
                'Not available',
            style: MobileType.body.style(),
          ),
        ],
      ),
      const SizedBox(height: 8),
      InfoPanel(
        title: 'Environment',
        verticalPadding: 10,
        children: [
          PanelRow(
            label: 'Green-Score',
            value: product.greenScore == '?'
                ? 'Not available'
                : envPoints == null
                ? product.greenScore
                : '${product.greenScore}, $envPoints out of 100',
          ),
          // The API doesn't return these yet; Figma keeps the rows visible.
          const PanelRow(label: 'Carbon footprint', value: 'Not available'),
          const PanelRow(label: 'Packaging', value: 'Not available'),
          const PanelRow(
            label: 'Origin of ingredients',
            value: 'Not available',
          ),
        ],
      ),
      const SizedBox(height: 8),
      Text('Recommendations', style: MobileType.section.style()),
      const SizedBox(height: 8),
      if (detail.alternatives.isEmpty)
        Text(
          'No better alternatives were found for this product.',
          style: MobileType.body.style(AppColors.textSecondary),
        )
      else
        for (final alt in detail.alternatives) ...[
          if (alternativeBuilder != null) alternativeBuilder!(alt),
          const SizedBox(height: 8),
        ],
      Text(
        sourceLabel ??
            'Source: Open Food Facts, product ${product.barcode}. '
                'Values are per ${detail.nutritionUnit} as sold.',
        style: MobileType.metadata.style(AppColors.textTertiary),
      ),
    ];
  }

  // "Nutrition: Nutri-Score B (50% weight)" -> "Nutrition (Nutri-Score B)",
  // the wording used in the Figma bars.
  String _barLabel(String raw) {
    final match = RegExp(
      r'^(.+?):\s*(.+?)\s*\((\d+% weight|not counted)\)$',
    ).firstMatch(raw);
    if (match == null) return raw;
    return '${match.group(1)} (${match.group(2)})';
  }
}

class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb({required this.name, required this.originLabel});

  final String name, originLabel;

  @override
  Widget build(BuildContext context) {
    final muted = MobileType.supporting.style(AppColors.textMuted);
    return Row(
      spacing: AppSpacing.gap,
      children: [
        // "Discover" goes back to the list the product was opened from.
        InkWell(
          onTap: () => Navigator.maybePop(context),
          child: Text(
            originLabel,
            style: MobileType.supporting.style(AppColors.textBrand),
          ),
        ),
        Text('/', style: muted),
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: muted,
          ),
        ),
      ],
    );
  }
}

class _CompareButton extends StatelessWidget {
  const _CompareButton({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // FilledButton gives the hover and press feedback for free.
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(AppDimensions.touch),
        backgroundColor: selected ? AppColors.brandSubtle : AppColors.brand,
        foregroundColor: selected ? AppColors.textBrand : AppColors.textOnBrand,
        side: selected ? const BorderSide(color: AppColors.borderBrand) : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        textStyle: MobileType.control.style(),
      ),
      child: Text(selected ? '✓ Added to comparison' : '+ Compare'),
    );
  }
}
