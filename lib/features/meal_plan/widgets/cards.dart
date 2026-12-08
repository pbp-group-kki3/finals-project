import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../models/meal_plan.dart';
import '../models/recipe.dart';
import '../utils/formatters.dart';
import 'buttons.dart';
import 'meal_plan_style.dart';

class MealPlanBadge extends StatelessWidget {
  const MealPlanBadge(this.label, {super.key, this.success = false});

  final String label;
  final bool success;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: success ? AppColors.successSubtle : AppColors.bgSubtle,
        borderRadius: BorderRadius.circular(success ? 8 : AppRadius.pill),
      ),
      child: Text(
        label,
        style: MobileType.metadataStrong.style(
          success ? AppColors.success : AppColors.textMuted,
        ),
      ),
    );
  }
}

List<Widget> planTagBadges(MealPlanSummary plan) {
  return [
    if (plan.dietLabels.isEmpty)
      const MealPlanBadge('No preference')
    else
      for (final label in plan.dietLabels)
        MealPlanBadge(label, success: label.toLowerCase() == 'halal'),
    MealPlanBadge(calorieGoalLabel(plan.calorieGoal)),
  ];
}

class PhotoWell extends StatelessWidget {
  const PhotoWell({
    super.key,
    required this.imageUrl,
    required this.height,
    this.width,
    this.radius = 0,
    this.showLabel = false,
  });

  final String imageUrl;
  final double height;
  final double? width;
  final double radius;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: MealPlanStyle.photoWell,
      alignment: Alignment.center,
      child: showLabel
          ? Text(
              'No photo',
              style: MobileType.metadata.style(AppColors.textTertiary),
            )
          : null,
    );
    final image = imageUrl.isEmpty
        ? placeholder
        : Image.network(
            imageUrl,
            width: width,
            height: height,
            fit: BoxFit.cover,
            webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
            loadingBuilder: (context, child, progress) =>
                progress == null ? child : placeholder,
            errorBuilder: (_, _, _) => placeholder,
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ExcludeSemantics(child: image),
    );
  }
}

class _Surface extends StatelessWidget {
  const _Surface({
    required this.child,
    required this.radius,
    this.onTap,
    this.bordered = true,
  });

  final Widget child;
  final double radius;
  final VoidCallback? onTap;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: bordered
            ? const BorderSide(color: AppColors.borderDefault)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? child : InkWell(onTap: onTap, child: child),
    );
  }
}

class RecipeCard extends StatelessWidget {
  const RecipeCard({super.key, required this.recipe, this.onTap});

  final RecipeSummary recipe;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final meta = recipeCardMeta(recipe);
    final nutrition = recipeCardNutrition(recipe);
    return Semantics(
      button: onTap != null,
      label: recipe.title,
      child: _Surface(
        radius: AppRadius.card,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PhotoWell(
              imageUrl: recipe.imageUrl,
              height: 190,
              width: double.infinity,
              showLabel: true,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: spaced([
                  if (recipe.labels.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (index, label) in recipe.labels.indexed)
                          MealPlanBadge(label, success: index == 0),
                      ],
                    ),
                  Text(recipe.title, style: MobileType.title.style()),
                  if (meta.isNotEmpty)
                    Text(
                      meta,
                      style: MobileType.metadata.style(AppColors.textMuted),
                    ),
                  if (nutrition.isNotEmpty)
                    Text(
                      nutrition,
                      style: MobileType.metadata.style(AppColors.textTertiary),
                    ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LinkCard extends StatelessWidget {
  const LinkCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      child: _Surface(
        radius: AppRadius.control,
        bordered: false,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: MobileType.control.style()),
                    const SizedBox(height: MealPlanStyle.gap),
                    Text(
                      subtitle,
                      style: MobileType.body.style(AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              const Icon(
                AppIcons.chevron,
                size: AppDimensions.icon,
                color: AppColors.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PlanCard extends StatelessWidget {
  const PlanCard({super.key, required this.plan, this.onTap});

  final MealPlanSummary plan;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: plan.name,
      child: _Surface(
        radius: AppRadius.card,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: spaced([
              Text(plan.name, style: MobileType.section.style()),
              Text(
                planDatesLine(plan.startDate, plan.endDate, plan.days),
                style: MobileType.metadata.style(AppColors.textMuted),
              ),
              Wrap(spacing: 8, runSpacing: 8, children: planTagBadges(plan)),
              Text(
                'Open plan →',
                style: MobileType.control.style(AppColors.textBrand),
              ),
            ], 12),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final shape = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.5),
      Radius.circular(radius),
    );
    for (final metric in (Path()..addRRect(shape)).computeMetrics()) {
      var start = 0.0;
      while (start < metric.length) {
        final end = math.min(start + 6, metric.length);
        canvas.drawPath(metric.extractPath(start, end), paint);
        start = end + 4;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}

class NewPlanTile extends StatelessWidget {
  const NewPlanTile({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: CustomPaint(
        painter: const _DashedBorderPainter(
          color: AppColors.borderStrong,
          radius: AppRadius.card,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              child: Column(
                children: [
                  Text(
                    '+ Create meal plan',
                    textAlign: TextAlign.center,
                    style: MobileType.section.style(AppColors.textBrand),
                  ),
                  const SizedBox(height: MealPlanStyle.gap),
                  Text(
                    'Pick a diet, number of days and a calorie goal.',
                    textAlign: TextAlign.center,
                    style: MobileType.metadata.style(AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PlanMealRow extends StatelessWidget {
  const PlanMealRow({
    super.key,
    required this.meal,
    required this.onReplace,
    required this.onView,
  });

  final PlanMeal meal;
  final VoidCallback? onReplace;
  final VoidCallback? onView;

  @override
  Widget build(BuildContext context) {
    final recipe = meal.recipe;
    final meta = mealMeta(recipe);
    final macros = macrosLine(recipe);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PhotoWell(
            imageUrl: recipe.imageUrl,
            width: 72,
            height: 72,
            radius: AppRadius.cell,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...spaced([
                  Text(
                    meal.slotLabel.toUpperCase(),
                    style: MobileType.eyebrow.style(AppColors.textBrand),
                  ),
                  Text(recipe.title, style: MobileType.control.style()),
                  if (meta.isNotEmpty)
                    Text(
                      meta,
                      style: MobileType.metadata.style(AppColors.textMuted),
                    ),
                  if (macros.isNotEmpty)
                    Text(
                      macros,
                      style: MobileType.metadata.style(AppColors.textTertiary),
                    ),
                ], 4),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    MealPlanButton(
                      label: 'Replace',
                      tone: MealPlanButtonTone.secondary,
                      height: 36,
                      expand: false,
                      onPressed: onReplace,
                    ),
                    MealPlanButton(
                      label: 'View',
                      tone: MealPlanButtonTone.ghost,
                      height: 36,
                      expand: false,
                      onPressed: onView,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DayCard extends StatelessWidget {
  const DayCard({
    super.key,
    required this.day,
    required this.onReplace,
    required this.onView,
  });

  final PlanDay day;
  final ValueChanged<PlanMeal>? onReplace;
  final ValueChanged<PlanMeal> onView;

  @override
  Widget build(BuildContext context) {
    final calories = day.calories;
    final replace = onReplace;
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
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Day ${day.day}', style: MobileType.control.style()),
                    Text(
                      formatWeekdayDate(day.date),
                      style: MobileType.body.style(AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              if (calories != null)
                MealPlanBadge(caloriesLabel(calories), success: true),
            ],
          ),
          for (final meal in day.meals)
            PlanMealRow(
              meal: meal,
              onReplace: replace == null ? null : () => replace(meal),
              onView: meal.recipe.available && meal.recipe.id > 0
                  ? () => onView(meal)
                  : null,
            ),
        ]),
      ),
    );
  }
}

class ReplaceOptionCard extends StatelessWidget {
  const ReplaceOptionCard({
    super.key,
    required this.option,
    required this.onChoose,
    this.busy = false,
  });

  final ReplacementOption option;
  final VoidCallback? onChoose;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final recipe = option.recipe;
    final meta = optionMeta(recipe);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Row(
        children: [
          PhotoWell(
            imageUrl: recipe.imageUrl,
            width: 96,
            height: 72,
            radius: AppRadius.cell,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(recipe.title, style: MobileType.title.style()),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    meta,
                    style: MobileType.metadata.style(AppColors.textMuted),
                  ),
                ],
                const SizedBox(height: 8),
                const MealPlanBadge('Fits your diet', success: true),
              ],
            ),
          ),
          const SizedBox(width: 16),
          MealPlanButton(
            label: 'Choose',
            height: 36,
            expand: false,
            busy: busy,
            onPressed: onChoose,
          ),
        ],
      ),
    );
  }
}

class RecipePanel extends StatelessWidget {
  const RecipePanel({
    super.key,
    required this.title,
    required this.children,
    this.verticalPadding = 10,
  });

  final String title;
  final List<Widget> children;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: verticalPadding),
      decoration: BoxDecoration(
        color: AppColors.bgCanvas,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: spaced([
          Text(title, style: MobileType.control.style()),
          ...children,
        ]),
      ),
    );
  }
}
