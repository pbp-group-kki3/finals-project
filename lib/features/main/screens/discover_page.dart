import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_chips.dart';
import '../../../core/widgets/mobile_search.dart';
import '../../../core/widgets/mobile_navigation.dart';
import '../../comparison/controllers/comparison_controller.dart';
import '../../comparison/services/discovery_comparison_product.dart';
import '../../comparison/screens/comparison_page.dart';
import '../../comparison/widgets/comparison_scope.dart';
import '../../comparison/widgets/comparison_tray.dart';
import '../../food_of_the_day/models/meal_of_the_day.dart';
import '../../food_of_the_day/services/food_of_the_day_service.dart';
import '../models/product.dart';
import '../providers/discover_provider.dart';
import 'product_detail_page.dart';
import '../services/product_service.dart';
import '../widgets/discover_states.dart';
import '../widgets/filters_dialog.dart';
import '../widgets/food_of_the_day_banner.dart';
import '../widgets/login_prompt.dart';
import '../widgets/product_actions.dart';
import '../widgets/product_card.dart';

/// Discovery tab: search or browse products, filter, favorite, compare.
class DiscoverPage extends StatelessWidget {
  const DiscoverPage({super.key});

  @override
  Widget build(BuildContext context) {
    final view = ComparisonScope(
      builder: (context, store) => Theme(data: AppTheme.mobile, child: _DiscoverView(store)),
    );
    final hasSharedStore = context.select<DiscoverProvider?, bool>((store) => store != null);
    if (hasSharedStore) return view;
    // Standalone previews and tests can still mount Discovery with just a session.
    return ChangeNotifierProvider<DiscoverProvider>(
      create: (context) =>
          DiscoverProvider(ProductService(context.read<CookieRequest>()))
            ..load(),
      child: view,
    );
  }
}

class _DiscoverView extends StatefulWidget {
  const _DiscoverView(this.store);
  final ComparisonController store;

  @override
  State<_DiscoverView> createState() => _DiscoverViewState();
}

class _DiscoverViewState extends State<_DiscoverView> {
  final _controller = TextEditingController();
  MealOfTheDay? _meal;
  late final discovery = context.read<DiscoverProvider>();
  final _scroll = ScrollController();
  bool _syncing = false;

  void _readSelection() {
    if (_syncing) return;
    _syncing = true;
    widget.store.replaceSelection(
      discovery.compareSelection
          .map(DiscoveryComparisonProduct.fromProduct)
          .nonNulls,
    );
    _syncing = false;
  }

  void _removeDeselected() {
    if (_syncing) return;
    _syncing = true;
    for (final product in discovery.compareSelection) {
      if (!widget.store.contains(product.barcode)) {
        discovery.toggleCompare(product);
      }
    }
    _syncing = false;
  }

  void _browse() {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  late final _actions = ProductActions(onLogin: _goToLogin);

  @override
  void initState() {
    super.initState();
    FoodOfTheDayService.mealStateVersion.addListener(_loadMeal);
    _readSelection();
    discovery.addListener(_readSelection);
    widget.store.addListener(_removeDeselected);
    _loadMeal();
  }

  @override
  void dispose() {
    FoodOfTheDayService.mealStateVersion.removeListener(_loadMeal);
    discovery.removeListener(_readSelection);
    widget.store.removeListener(_removeDeselected);
    _scroll.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _openDailyMeal() =>
      AppShell.openSecondary(context, SecondaryDestination.foodOfTheDay);

  Future<void> _loadMeal() async {
    final service = FoodOfTheDayService(context.read<CookieRequest>());
    final result = await service.fetchTodayAndPastMeals();
    if (!mounted || !result.success) return;
    setState(() => _meal = result.data!.today);
  }

  Future<void> _saveMeal() async {
    final meal = _meal;
    if (meal == null) return;
    final request = context.read<CookieRequest>();
    if (!request.loggedIn) {
      showLoginPrompt(context, 'Log in to save recipes.', _goToLogin);
      return;
    }
    final result = await FoodOfTheDayService(
      request,
    ).toggleSaveMeal(meal.id, recipeTitle: meal.recipe?.title);
    if (!mounted) return;
    if (!result.success) {
      _actions.snack(
        context,
        result.message ?? 'Could not update this recipe.',
      );
    }
  }

  // Both can be called from the product page, which sits above the shell,
  // so close it first to make the target tab visible.
  void _goToLogin() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    AppShell.selectPrimary(context, PrimaryDestination.profile);
  }

  void _openComparison() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (routeContext) => ChangeNotifierProvider.value(
          value: discovery,
          child: ComparisonPage(
            controller: widget.store,
            onRequestAuthentication: _goToLogin,
            onAddProduct: () {
              Navigator.pop(routeContext);
              _browse();
            },
          ),
        ),
      ),
    );
  }

  void _openDetail(Product product) {
    final provider = context.read<DiscoverProvider>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<DiscoverProvider>.value(
          value: provider,
          child: ProductDetailPage(summary: product, actions: _actions),
        ),
      ),
    );
  }

  void _search() => context.read<DiscoverProvider>().search(_controller.text);

  void _clearSearch() {
    final provider = context.read<DiscoverProvider>();
    _controller.clear();
    // Only hit the API again when a search was actually showing.
    if (provider.query.isNotEmpty) provider.search('');
  }

  void _resetAll() {
    _controller.clear();
    context.read<DiscoverProvider>().reset();
  }

  Future<void> _openFilters() async {
    final provider = context.read<DiscoverProvider>();
    final result = await showFiltersDialog(context, provider.filters);
    if (result != null) provider.applyFilters(result);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DiscoverProvider>();
    final width = MediaQuery.sizeOf(context).width;
    final gutter = AppBreakpoint.fromWidth(width).gutter;
    // The floating nav bar needs 116 below the last item, plus the safe area.
    final bottom = 116 + MediaQuery.paddingOf(context).bottom;

    final list = ListView(
      controller: _scroll,
      padding: EdgeInsets.fromLTRB(gutter, 0, gutter, bottom),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: _content(provider),
    );
    if (provider.compareSelection.isEmpty) return list;
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        children: [
          Expanded(child: list),
          Padding(
            padding: EdgeInsets.fromLTRB(
              gutter,
              0,
              gutter,
              MediaQuery.paddingOf(context).bottom + 10,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: constraints.maxHeight * .45,
              ),
              child: SingleChildScrollView(
                child: ComparisonTray(
                  controller: widget.store,
                  onCompare: _openComparison,
                  onAddProduct: _browse,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Search field with the green filter button beside it. A search only runs
  // on submit, never per keystroke, to respect the Open Food Facts rate limit.
  Widget _searchRow() => Row(
    spacing: AppSpacing.gap,
    children: [
      Expanded(
        child: SpoonFeedSearchField(
          controller: _controller,
          hint: 'Search a product name',
          label: 'Search products',
          onSubmitted: (_) => _search(),
          onClear: _clearSearch,
        ),
      ),
      SpoonFeedAdjustmentButton(
        label: 'Filters and sort',
        onPressed: _openFilters,
      ),
    ],
  );

  // The Discover header (title, search, quick filters) stays on screen in every
  // state; only the part below it changes with the request status.
  List<Widget> _content(DiscoverProvider provider) {
    return [
      const SizedBox(height: 16),
      if (_meal?.recipe != null)
        FoodOfTheDayBanner(
          meal: _meal!,
          onOpen: _openDailyMeal,
          onSave: _saveMeal,
        )
      else
        MobileAction('Food of the Day', _openDailyMeal,
            style: MobileActionStyle.secondary),
      const SizedBox(height: AppSpacing.section),
      Text('Discover products', style: MobileType.page.style()),
      const SizedBox(height: 8),
      _searchRow(),
      const SizedBox(height: 8),
      _QuickFilters(provider: provider),
      const SizedBox(height: 8),
      ..._body(provider),
      const SizedBox(height: 8),
      const _Footer(),
    ];
  }

  List<Widget> _body(DiscoverProvider provider) {
    switch (provider.status) {
      case DiscoverStatus.loading:
        return const [ResultsSkeleton()];
      case DiscoverStatus.empty:
        return [NoResultsView(onClear: _resetAll)];
      case DiscoverStatus.error:
        return [
          LoadFailedView(
            message: provider.errorMessage,
            onRetry: provider.retry,
          ),
        ];
      case DiscoverStatus.success:
        return _results(provider);
    }
  }

  List<Widget> _results(DiscoverProvider provider) {
    final count = provider.products.length;
    return [
      SizedBox(
        height: 20,
        child: Row(
          children: [
            Text('$count', style: MobileType.supporting.style()),
            const SizedBox(width: 4),
            Text(
              count == 1 ? 'matching product' : 'matching products',
              style: MobileType.supporting.style(AppColors.textMuted),
            ),
          ],
        ),
      ),
      if (provider.stale) ...[
        const SizedBox(height: 4),
        Text(
          'Showing saved results. Open Food Facts is not responding.',
          style: MobileType.metadata.style(AppColors.textSecondary),
        ),
      ],
      const SizedBox(height: 8),
      // Cards stack on a phone and flow into columns on wider screens.
      ResponsiveGrid(
        minItemWidth: 320,
        spacing: 12,
        children: [
          for (final product in provider.products)
            ProductCard(
              key: ValueKey(product.barcode),
              product: product,
              inCompare: provider.isInCompare(product.barcode),
              onFavorite: () => _actions.favorite(context, product),
              onCompare: () => _actions.compare(context, product),
              onDetails: () => _openDetail(product),
            ),
        ],
      ),
    ];
  }
}

// Halal, Grade A–B and Not ultra-processed: one tap each, scrolls sideways.
class _QuickFilters extends StatelessWidget {
  const _QuickFilters({required this.provider});

  final DiscoverProvider provider;

  @override
  Widget build(BuildContext context) => SpoonFeedChipGroup(
    scrollable: true,
    children: [
      SpoonFeedChip(
        label: 'Halal',
        selected: provider.halalOn,
        onPressed: provider.toggleHalal,
      ),
      SpoonFeedChip(
        label: 'Grade A–B',
        selected: provider.gradeABOn,
        onPressed: provider.toggleGradeAB,
      ),
      SpoonFeedChip(
        label: 'Not ultra-processed',
        selected: provider.notUltraOn,
        onPressed: provider.toggleNotUltra,
      ),
    ],
  );
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.borderSubtle)),
    ),
    child: Text(
      '© 2026 PBP Kelompok 3 KKI. Fakultas Ilmu Komputer, Universitas Indonesia.',
      style: MobileType.secondary.style(AppColors.textSecondary),
    ),
  );
}
