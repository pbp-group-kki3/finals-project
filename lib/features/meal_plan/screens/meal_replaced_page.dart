import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../models/meal_plan.dart';
import '../services/meal_plan_api.dart';
import '../utils/formatters.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/meal_plan_style.dart';
import 'my_plans_page.dart';
import 'replace_meal_sheet.dart';

class MealReplacedPage extends StatefulWidget {
  const MealReplacedPage({
    super.key,
    required this.api,
    required this.plan,
    required this.day,
    required this.meal,
  });

  final MealPlanApi api;
  final MealPlanSummary plan;
  final PlanDay day;
  final PlanMeal meal;

  static Route<void> route({
    required MealPlanApi api,
    required MealPlanSummary plan,
    required PlanDay day,
    required PlanMeal meal,
  }) {
    return MaterialPageRoute<void>(
      builder: (_) =>
          MealReplacedPage(api: api, plan: plan, day: day, meal: meal),
    );
  }

  @override
  State<MealReplacedPage> createState() => _MealReplacedPageState();
}

class _MealReplacedPageState extends State<MealReplacedPage> {
  late PlanDay _day = widget.day;
  late PlanMeal _meal = widget.meal;

  Future<void> _replaceAgain() async {
    final replaced = await showReplaceMealSheet(
      context,
      api: widget.api,
      plan: widget.plan,
      day: _day,
      meal: _meal,
    );
    if (replaced == null || !mounted) {
      return;
    }
    final meal = replaced.toPlanMeal();
    setState(() {
      _meal = meal;
      _day = _day.withMeal(meal);
    });
  }

  @override
  Widget build(BuildContext context) {
    final others = [
      for (final meal in _day.meals)
        if (meal.id != _meal.id) '${meal.slotLabel} · ${meal.recipe.title}',
    ];
    return Theme(
      data: AppTheme.mobile,
      child: SpoonFeedSecondaryLayout(
        title: widget.plan.name,
        child: ListView(
          padding: const EdgeInsets.only(bottom: MealPlanStyle.pageBottom),
          children: spaced([
            Text(
              '${_meal.slotLabel.toUpperCase()} REPLACED',
              style: MobileType.eyebrow.style(AppColors.textBrand),
            ),
            Text(
              'Day ${_day.day} · ${weekdayName(_day.date)}',
              style: MobileType.section.style(),
            ),
            LinkCard(
              title: _meal.recipe.title,
              subtitle: replacedMealLine(_meal.slotLabel, _meal.recipe),
              onTap: _replaceAgain,
            ),
            if (others.isNotEmpty)
              Text(
                others.join('\n'),
                style: MobileType.body.style(AppColors.textSecondary),
              ),
            MealPlanButton(
              label: 'My plans',
              height: 48,
              onPressed: () => MyPlansPage.open(context),
            ),
          ]),
        ),
      ),
    );
  }
}
