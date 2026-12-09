import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../food_of_the_day/models/meal_of_the_day.dart';
import '../../../core/widgets/mobile_actions.dart';
import 'product_actions.dart';

/// "Meal of the Day" card at the end of the Discover results. It only shows
/// today's meal; the full recipe lives in the Food of the Day module.
class FoodOfTheDayBanner extends StatelessWidget {
  const FoodOfTheDayBanner({
    super.key,
    required this.meal,
    required this.onOpen,
    required this.onSave,
  });

  final MealOfTheDay meal;
  final VoidCallback onOpen, onSave;

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December',
  ];
  static const _days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday',
    'Sunday',
  ];

  // "2026-10-25" -> "Sunday, 25 October"
  String _date(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return '${_days[parsed.weekday - 1]}, ${parsed.day} '
        '${_months[parsed.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final recipe = meal.recipe;
    if (recipe == null) return const SizedBox.shrink();

    final meta = [
      if (recipe.readyInMinutes != null) '${recipe.readyInMinutes} min',
      if (recipe.servings != null) 'Serves ${recipe.servings}',
      if (recipe.calories != null) '${recipe.calories} kcal per serving',
    ];
    final image = recipe.image;
    const muted = AppColors.textOnFeatureMuted;

    return Stack(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
          decoration: BoxDecoration(
            color: AppColors.bgFeature,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    child: SizedBox(
                      height: 207,
                      width: double.infinity,
                      child: image == null || image.isEmpty
                          ? const ColoredBox(color: AppColors.bgFeature)
                          : Image.network(
                              image,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stack) =>
                                  const ColoredBox(color: AppColors.bgFeature),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'MEAL OF THE DAY',
                    style: MobileType.eyebrow
                        .style(AppColors.textFeatureAccent)
                        .copyWith(height: 16 / 10, letterSpacing: 0.6),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _date(meal.date),
                    style: MobileType.eyebrow
                        .style(muted)
                        .copyWith(
                          height: 16 / 10,
                          fontWeight: FontWeight.w500,
                          fontVariations: const [FontVariation('wght', 500)],
                        ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    recipe.title,
                    style: MobileType.editorialHeading
                        .style(AppColors.textOnFeature)
                        .copyWith(height: 24 / 20),
                  ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _Meta(parts: meta),
                  ],
                  const SizedBox(height: 12),
                  if (recipe.dishTypes.isNotEmpty) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final type in recipe.dishTypes.take(2))
                          _DishTag(label: _capitalize(type)),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Semantics(
                      button: true,
                      label: 'See recipe',
                      excludeSemantics: true,
                      child: GestureDetector(
                        onTap: onOpen,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.textOnFeature,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            'See recipe',
                            style: MobileType.metadataStrong
                                .style(AppColors.bgFeature)
                                .copyWith(height: 20 / 11),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                bottom: -23,
                left: 0,
                right: 0,
                child: Center(
                  child: ExcludeSemantics(
                    child: SvgPicture.asset(
                      'assets/icons/discover/dots.svg',
                      width: 26,
                      height: 9,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 22,
          right: 22,
          child: SpoonFeedCollectionButton.favorite(
            selected: meal.isSaved,
            label: favoriteLabel(recipe.title, meal.isSaved),
            onPressed: onSave,
          ),
        ),
      ],
    );
  }

  String _capitalize(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}

class _Meta extends StatelessWidget {
  const _Meta({required this.parts});

  final List<String> parts;

  @override
  Widget build(BuildContext context) {
    final style = MobileType.secondary
        .style(AppColors.textOnFeatureMuted)
        .copyWith(height: 20 / 11);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 4,
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0)
            Container(width: 1, height: 12, color: AppColors.textOnFeatureMuted),
          Text(parts[i], style: style),
        ],
      ],
    );
  }
}

class _DishTag extends StatelessWidget {
  const _DishTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(
      border: Border.all(color: AppColors.textOnFeature),
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
    child: Text(
      label,
      style: MobileType.eyebrow
          .style(AppColors.textOnFeature)
          .copyWith(
            height: 16 / 10,
            fontWeight: FontWeight.w500,
            fontVariations: const [FontVariation('wght', 500)],
          ),
    ),
  );
}
