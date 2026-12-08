import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../models/meal_plan.dart';
import '../utils/formatters.dart';
import 'meal_plan_style.dart';

Future<T?> showMealPlanSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: AppColors.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      side: BorderSide(color: AppColors.borderDefault),
    ),
    builder: (sheetContext) =>
        Theme(data: AppTheme.mobile, child: builder(sheetContext)),
  );
}

class SheetFrame extends StatelessWidget {
  const SheetFrame({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: spaced([
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          ...children,
        ]),
      ),
    );
  }
}

Future<bool> confirmDeletePlan(
  BuildContext context,
  MealPlanSummary plan,
) async {
  final confirmed = await showSpoonFeedDialog<bool>(
    context,
    builder: (dialogContext) => SpoonFeedDialog(
      title: 'Delete this plan?',
      description:
          '“${plan.name}” and its ${daysLabel(plan.days)} of meals will be removed. '
          "This can't be undone.",
      primary: MobileAction(
        'Delete plan',
        () => Navigator.of(dialogContext).pop(true),
        style: MobileActionStyle.destructive,
      ),
      secondary: MobileAction(
        'Cancel',
        () => Navigator.of(dialogContext).pop(false),
        style: MobileActionStyle.secondary,
      ),
    ),
  );
  return confirmed ?? false;
}
