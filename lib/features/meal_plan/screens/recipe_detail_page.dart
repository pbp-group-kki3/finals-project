import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../models/recipe.dart';
import '../services/meal_plan_api.dart';
import '../utils/formatters.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/meal_plan_style.dart';
import '../widgets/status_views.dart';

class RecipeDetailPage extends StatefulWidget {
  const RecipeDetailPage({super.key, required this.recipe});

  final RecipeSummary recipe;

  static Route<void> route(RecipeSummary recipe) {
    return MaterialPageRoute<void>(
      builder: (_) => RecipeDetailPage(recipe: recipe),
    );
  }

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  late final MealPlanApi _api = MealPlanApi(context.read<CookieRequest>());

  RecipeDetail? _detail;
  bool _loading = true;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await _api.fetchRecipe(widget.recipe.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _openSource(String url) async {
    final uri = Uri.tryParse(url);
    final opened =
        uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      showMealPlanMessage(
        context,
        "Couldn't open the original recipe.",
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    final recipe = detail?.recipe ?? widget.recipe;
    final meta = recipeDetailMeta(recipe);
    final error = _error;
    return Theme(
      data: AppTheme.mobile,
      child: SpoonFeedSecondaryLayout(
        title: recipe.title,
        child: ListView(
          padding: const EdgeInsets.only(bottom: MealPlanStyle.pageBottom),
          children: spaced([
            PhotoWell(
              imageUrl: recipe.imageUrl,
              height: 184,
              width: double.infinity,
              radius: 12,
            ),
            if (meta.isNotEmpty)
              Text(meta, style: MobileType.body.style(AppColors.textSecondary)),
            if (_loading)
              const MealPlanLoading()
            else if (error != null)
              MealPlanError(error: error, onRetry: _load)
            else if (detail != null) ...[
              Text(
                'Ingredients and nutrition',
                style: MobileType.section.style(),
              ),
              _ingredients(detail),
              _nutrition(detail.recipe),
              _steps(detail),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _ingredients(RecipeDetail detail) {
    final servings = detail.recipe.servings;
    return RecipePanel(
      title: servings == null
          ? 'Ingredients'
          : 'Ingredients (serves $servings)',
      verticalPadding: 16,
      children: detail.ingredients.isEmpty
          ? [
              Text(
                'Ingredient breakdown is not available for this recipe.',
                style: MobileType.body.style(AppColors.textMuted),
              ),
            ]
          : [
              for (final item in detail.ingredients)
                Text(
                  '•  $item',
                  style: MobileType.body.style(AppColors.textMuted),
                ),
            ],
    );
  }

  Widget _nutrition(RecipeSummary recipe) {
    final calories = recipe.calories;
    final protein = recipe.protein;
    final fat = recipe.fat;
    final carbs = recipe.carbs;
    final rows = [
      if (calories != null) ('Calories', caloriesLabel(calories)),
      if (protein != null) ('Protein', _grams(protein)),
      if (fat != null) ('Fat', _grams(fat)),
      if (carbs != null) ('Carbohydrates', _grams(carbs)),
    ];
    return RecipePanel(
      title: 'Nutrition per serving',
      children: rows.isEmpty
          ? [
              Text(
                'Nutrition details are not available for this recipe.',
                style: MobileType.body.style(AppColors.textMuted),
              ),
            ]
          : [
              for (final (label, value) in rows)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: MobileType.body.style(AppColors.textMuted),
                      ),
                    ),
                    const SizedBox(width: MealPlanStyle.gap),
                    Text(value, style: MobileType.control.style()),
                  ],
                ),
            ],
    );
  }

  Widget _steps(RecipeDetail detail) {
    final source = detail.recipe.sourceUrl;
    return RecipePanel(
      title: 'Steps',
      children: detail.steps.isEmpty
          ? [
              Text(
                'This recipe has no step-by-step instructions on Spoonacular.',
                style: MobileType.body.style(AppColors.textMuted),
              ),
              if (source.isNotEmpty)
                LinkText(
                  'Read the steps on the original recipe  →',
                  onTap: () => _openSource(source),
                ),
            ]
          : [
              for (final (index, step) in detail.steps.indexed)
                Text(
                  '${index + 1}.  $step',
                  style: MobileType.body.style(AppColors.textMuted),
                ),
            ],
    );
  }

  String _grams(double value) {
    return value == value.roundToDouble()
        ? '${value.round()} g'
        : '${value.toStringAsFixed(1)} g';
  }
}
