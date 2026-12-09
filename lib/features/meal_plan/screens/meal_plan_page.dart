import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../../../core/widgets/mobile_navigation.dart';
import '../models/plan_form_options.dart';
import '../models/recipe.dart';
import '../services/meal_plan_api.dart';
import '../utils/formatters.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/fields.dart';
import '../widgets/meal_plan_style.dart';
import '../widgets/status_views.dart';
import 'create_plan_page.dart';
import 'my_plans_page.dart';
import 'recipe_detail_page.dart';

class MealPlanPage extends StatelessWidget {
  const MealPlanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.mobile,
      child: const ColoredBox(
        color: AppColors.bgCanvas,
        child: RecipesView(filtered: false),
      ),
    );
  }
}

class FilteredRecipesPage extends StatelessWidget {
  const FilteredRecipesPage({super.key, required this.filters});

  final RecipeFilters filters;

  static Route<void> route(RecipeFilters filters) {
    return MaterialPageRoute<void>(
      builder: (_) => FilteredRecipesPage(filters: filters),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.mobile,
      child: SpoonFeedSecondaryLayout(
        title: 'Recipes',
        child: RecipesView(filtered: true, initialFilters: filters),
      ),
    );
  }
}

class RecipesView extends StatefulWidget {
  const RecipesView({
    super.key,
    required this.filtered,
    this.initialFilters = const RecipeFilters(),
  });

  final bool filtered;
  final RecipeFilters initialFilters;

  @override
  State<RecipesView> createState() => _RecipesViewState();
}

class _RecipesViewState extends State<RecipesView> {
  late final CookieRequest _request = context.read<CookieRequest>();
  late final MealPlanApi _api = MealPlanApi(_request);

  late final TextEditingController _query = TextEditingController(
    text: widget.initialFilters.query,
  );
  late final TextEditingController _maxCalories = TextEditingController(
    text: widget.initialFilters.maxCalories?.toString() ?? '',
  );
  late final TextEditingController _maxMinutes = TextEditingController(
    text: widget.initialFilters.maxMinutes?.toString() ?? '',
  );
  late String _meal = widget.initialFilters.meal;
  late String _diet = widget.initialFilters.diet;
  late bool _glutenFree = widget.initialFilters.glutenFree;
  late bool _dairyFree = widget.initialFilters.dairyFree;
  late bool _sustainable = widget.initialFilters.sustainable;

  List<Choice> _mealTypes = PlanFormOptions.fallbackMealTypes;
  List<Choice> _diets = PlanFormOptions.fallbackDiets;

  late RecipeFilters _active = widget.initialFilters;
  List<RecipeSummary> _recipes = const [];
  int _total = 0;
  int? _nextPage;
  bool _loading = true;
  bool _loadingMore = false;
  ApiException? _error;
  int _loadId = 0;
  Timer? _sessionWatch;

  bool get _signedOut => !widget.filtered && (_error?.signedOut ?? false);

  List<Choice> get _dietChoices => [
    const Choice('', 'No preference'),
    ..._diets,
  ];

  @override
  void initState() {
    super.initState();
    _loadOptions();
    _load();
  }

  @override
  void dispose() {
    _sessionWatch?.cancel();
    _query.dispose();
    _maxCalories.dispose();
    _maxMinutes.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    try {
      final options = await _api.fetchFormOptions();
      if (!mounted) {
        return;
      }
      setState(() {
        if (options.mealTypes.isNotEmpty) {
          _mealTypes = options.mealTypes;
        }
        if (options.diets.isNotEmpty) {
          _diets = options.diets;
        }
      });
    } on ApiException {
      return;
    }
  }

  Future<void> _load() async {
    final loadId = ++_loadId;
    setState(() {
      _loading = true;
      if (!_signedOut) {
        _error = null;
      }
    });
    try {
      final page = await _api.fetchRecipes(_active);
      if (!mounted || loadId != _loadId) {
        return;
      }
      setState(() {
        _recipes = page.results;
        _total = page.total;
        _nextPage = page.nextPage;
        _error = null;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted || loadId != _loadId) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
    _watchSession();
  }

  void _watchSession() {
    _sessionWatch?.cancel();
    _sessionWatch = null;
    if (widget.filtered) {
      return;
    }
    final loggedIn = _request.loggedIn;
    _sessionWatch = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_request.loggedIn != loggedIn) {
        timer.cancel();
        _loadOptions();
        _load();
      }
    });
  }

  Future<void> _loadMore() async {
    final nextPage = _nextPage;
    if (nextPage == null || _loadingMore) {
      return;
    }
    setState(() => _loadingMore = true);
    try {
      final page = await _api.fetchRecipes(_active, page: nextPage);
      if (!mounted) {
        return;
      }
      setState(() {
        _recipes = [..._recipes, ...page.results];
        _total = page.total;
        _nextPage = page.nextPage;
        _loadingMore = false;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _loadingMore = false);
      showMealPlanMessage(context, error.message, error: true);
    }
  }

  RecipeFilters _formFilters() {
    return RecipeFilters(
      query: _query.text.trim(),
      meal: _meal,
      diet: _diet,
      maxCalories: int.tryParse(_maxCalories.text.trim()),
      maxMinutes: int.tryParse(_maxMinutes.text.trim()),
      glutenFree: _glutenFree,
      dairyFree: _dairyFree,
      sustainable: _sustainable,
    );
  }

  Future<void> _apply() async {
    FocusScope.of(context).unfocus();
    final filters = _formFilters();
    if (widget.filtered) {
      _active = filters;
      _load();
      return;
    }
    if (filters.toQuery().isEmpty) {
      _load();
      return;
    }
    await Navigator.of(context).push(FilteredRecipesPage.route(filters));
    if (mounted) {
      _clearForm();
    }
  }

  void _reset() {
    FocusScope.of(context).unfocus();
    _clearForm();
    if (widget.filtered) {
      _active = const RecipeFilters();
      _load();
    }
  }

  void _clearForm() {
    setState(() {
      _query.clear();
      _maxCalories.clear();
      _maxMinutes.clear();
      _meal = '';
      _diet = '';
      _glutenFree = false;
      _dairyFree = false;
      _sustainable = false;
    });
  }

  void _openAccount() {
    context.findAncestorWidgetOfExactType<SpoonFeedPrimaryLayout>()?.onSelected(
      PrimaryDestination.profile,
    );
  }

  void _openFoodOfTheDay() {
    if (context.findAncestorWidgetOfExactType<AppShell>() != null) {
      AppShell.openSecondary(context, SecondaryDestination.foodOfTheDay);
    }
  }

  List<String> _filterLabels(RecipeFilters filters) {
    final query = filters.query.trim();
    final maxCalories = filters.maxCalories;
    final maxMinutes = filters.maxMinutes;
    return [
      if (query.isNotEmpty) '“$query”',
      if (filters.meal.isNotEmpty) labelFor(_mealTypes, filters.meal),
      if (filters.diet.isNotEmpty) labelFor(_dietChoices, filters.diet),
      if (maxCalories != null) 'Max ${formatNumber(maxCalories)} kcal',
      if (maxMinutes != null) 'Max $maxMinutes min',
      if (filters.glutenFree) 'Gluten free',
      if (filters.dairyFree) 'Dairy free',
      if (filters.sustainable) 'Sustainable',
    ];
  }

  String _countText() {
    if (widget.filtered) {
      return filteredCount(_recipes.length, _filterLabels(_active));
    }
    final total = _total < _recipes.length ? _recipes.length : _total;
    return '${formatNumber(_recipes.length)} of ${formatNumber(total)} '
        'recipes match your filters.';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.brand,
      onRefresh: _load,
      child: _signedOut ? _buildGuest(context) : _buildRecipes(context),
    );
  }

  Widget _buildGuest(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        MealPlanStyle.gutter,
        MealPlanStyle.guestTop,
        MealPlanStyle.gutter,
        MealPlanStyle.tabBottom + MediaQuery.paddingOf(context).bottom,
      ),
      children: spaced([
        Text('Meal Plan', style: MobileType.page.style()),
        SpoonFeedAuthenticationRequired(
          icon: AppIcons.mealPlan,
          heading: 'Plan your meals, your way.',
          description:
              'Log in to create meal plans, choose recipes and see your personal plans.',
          onLogin: _openAccount,
          onSignUp: _openAccount,
        ),
        const MealPlanFooter(),
      ], AppSpacing.inset),
    );
  }

  Widget _buildRecipes(BuildContext context) {
    final error = _error;
    final padding = widget.filtered
        ? const EdgeInsets.only(bottom: MealPlanStyle.pageBottom)
        : EdgeInsets.fromLTRB(
            MealPlanStyle.gutter,
            MealPlanStyle.tabTop,
            MealPlanStyle.gutter,
            MealPlanStyle.tabBottom + MediaQuery.paddingOf(context).bottom,
          );
    return ListView(
      padding: padding,
      children: spaced([
        if (!widget.filtered) Text('Recipes', style: MobileType.page.style()),
        ButtonPair(
          first: MealPlanButton(
            label: 'My plans',
            tone: MealPlanButtonTone.secondary,
            onPressed: () => Navigator.of(context).push(MyPlansPage.route()),
          ),
          second: MealPlanButton(
            label: 'Create meal plan',
            onPressed: () => Navigator.of(context).push(CreatePlanPage.route()),
          ),
        ),
        if (!widget.filtered)
          LinkCard(
            title: 'Meal of the Day',
            subtitle: 'Featured recipe and community',
            onTap: _openFoodOfTheDay,
          ),
        _buildFilters(),
        if (_loading)
          const MealPlanLoading()
        else if (error != null)
          MealPlanError(error: error, onRetry: _load)
        else if (_recipes.isEmpty)
          const SpoonFeedEmptyState(
            heading: 'No matching recipes',
            description: 'Try a different search or reset the recipe filters.',
          )
        else ...[
          Text(_countText(), style: MobileType.body.style(AppColors.textMuted)),
          for (final recipe in _recipes)
            RecipeCard(
              recipe: recipe,
              onTap: recipe.available && recipe.id > 0
                  ? () => Navigator.of(
                      context,
                    ).push(RecipeDetailPage.route(recipe))
                  : null,
            ),
          if (_nextPage != null)
            _LoadMoreButton(busy: _loadingMore, onPressed: _loadMore),
        ],
        const DataNote(),
        if (!widget.filtered) const MealPlanFooter(),
      ]),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: spaced([
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FieldLabel('Search'),
              const SizedBox(height: 4),
              RecipeSearchField(controller: _query, onSubmit: _apply),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ChoiceMenuField(
                  label: 'Meal',
                  choices: _mealTypes,
                  selected: _meal,
                  onSelected: (value) => setState(() => _meal = value),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ChoiceMenuField(
                  label: 'Diet',
                  choices: _dietChoices,
                  selected: _diet,
                  onSelected: (value) => setState(() => _diet = value),
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: MealPlanTextField(
                  label: 'Max kcal',
                  controller: _maxCalories,
                  hint: 'e.g. 600',
                  number: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: MealPlanTextField(
                  label: 'Max minutes',
                  controller: _maxMinutes,
                  hint: 'e.g. 30',
                  number: true,
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              MealPlanCheckbox(
                label: 'Gluten free',
                value: _glutenFree,
                onChanged: (value) => setState(() => _glutenFree = value),
              ),
              MealPlanCheckbox(
                label: 'Dairy free',
                value: _dairyFree,
                onChanged: (value) => setState(() => _dairyFree = value),
              ),
              MealPlanCheckbox(
                label: 'Sustainable',
                value: _sustainable,
                onChanged: (value) => setState(() => _sustainable = value),
              ),
            ],
          ),
          ButtonPair(
            first: MealPlanButton(label: 'Apply filters', onPressed: _apply),
            second: MealPlanButton(
              label: 'Reset',
              tone: MealPlanButtonTone.secondary,
              onPressed: _reset,
            ),
          ),
        ]),
      ),
    );
  }
}

class _LoadMoreButton extends StatelessWidget {
  const _LoadMoreButton({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.borderDefault, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    'Load more recipes',
                    textAlign: TextAlign.center,
                    style: MobileType.title.style(AppColors.textTertiary),
                  ),
                ),
                const SizedBox(width: 18),
                busy
                    ? const SizedBox.square(
                        dimension: 22,
                        child: Padding(
                          padding: EdgeInsets.all(3),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      )
                    : const Icon(
                        Icons.keyboard_arrow_down,
                        size: 22,
                        color: AppColors.textTertiary,
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
