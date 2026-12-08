import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../models/meal_plan.dart';
import '../widgets/buttons.dart';
import '../widgets/meal_plan_style.dart';

class PlanUpdatedPage extends StatelessWidget {
  const PlanUpdatedPage({super.key, required this.plan});

  final MealPlanSummary plan;

  static Route<void> route(MealPlanSummary plan) {
    return MaterialPageRoute<void>(builder: (_) => PlanUpdatedPage(plan: plan));
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.mobile,
      child: SpoonFeedSecondaryLayout(
        title: '${plan.name} updated',
        child: ListView(
          padding: const EdgeInsets.only(bottom: MealPlanStyle.pageBottom),
          children: spaced([
            Text(
              'Your meal plan was updated.',
              style: MobileType.body.style(AppColors.textSecondary),
            ),
            MealPlanButton(
              label: 'View plan',
              height: 48,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ]),
        ),
      ),
    );
  }
}
