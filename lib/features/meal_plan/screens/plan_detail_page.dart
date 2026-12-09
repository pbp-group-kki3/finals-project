import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_chips.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../models/meal_plan.dart';
import '../services/meal_plan_api.dart';
import '../utils/formatters.dart';
import '../widgets/cards.dart';
import '../widgets/meal_plan_style.dart';
import '../widgets/sheets.dart';
import '../widgets/status_views.dart';
import 'edit_plan_page.dart';
import 'meal_replaced_page.dart';
import 'recipe_detail_page.dart';
import 'replace_meal_sheet.dart';

class PlanDetailPage extends StatefulWidget {
  const PlanDetailPage({super.key, required this.planId, this.name = ''});

  final int planId;
  final String name;

  static Route<void> route({required int planId, String name = ''}) {
    return MaterialPageRoute<void>(
      builder: (_) => PlanDetailPage(planId: planId, name: name),
    );
  }

  @override
  State<PlanDetailPage> createState() => _PlanDetailPageState();
}

class _PlanDetailPageState extends State<PlanDetailPage> {
  late final MealPlanApi _api = MealPlanApi(context.read<CookieRequest>());

  MealPlanDetail? _detail;
  bool _loading = true;
  bool _deleting = false;
  ApiException? _error;
  int _selectedDay = 0;
  List<GlobalKey> _dayKeys = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  String get _title {
    final name = _detail?.plan.name ?? widget.name;
    return name.isEmpty ? 'Meal plan' : name;
  }

  void _setDetail(MealPlanDetail detail) {
    _detail = detail;
    if (_dayKeys.length != detail.schedule.length) {
      _dayKeys = [for (final _ in detail.schedule) GlobalKey()];
    }
    if (_selectedDay >= detail.schedule.length) {
      _selectedDay = 0;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = _detail == null;
      _error = null;
    });
    try {
      final detail = await _api.fetchPlan(widget.planId);
      if (!mounted) {
        return;
      }
      setState(() {
        _setDetail(detail);
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      final keepShowing =
          _detail != null && !error.signedOut && !error.notFound;
      setState(() {
        _loading = false;
        if (!keepShowing) {
          _detail = null;
          _error = error;
        }
      });
      if (keepShowing) {
        showMealPlanMessage(context, error.message, error: true);
      }
    }
  }

  void _jumpTo(int index) {
    setState(() => _selectedDay = index);
    final target = _dayKeys[index].currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _replace(
    MealPlanSummary plan,
    PlanDay day,
    PlanMeal meal,
  ) async {
    final replaced = await showReplaceMealSheet(
      context,
      api: _api,
      plan: plan,
      day: day,
      meal: meal,
    );
    if (replaced == null || !mounted) {
      return;
    }
    final updatedDay = day.withMeal(replaced.toPlanMeal());
    final detail = _detail;
    if (detail != null) {
      setState(() {
        _setDetail(
          MealPlanDetail(
            plan: detail.plan,
            schedule: [
              for (final item in detail.schedule)
                item.day == updatedDay.day ? updatedDay : item,
            ],
            error: detail.error,
          ),
        );
      });
    }
    await Navigator.of(context).push(
      MealReplacedPage.route(
        api: _api,
        plan: plan,
        day: updatedDay,
        meal: replaced.toPlanMeal(),
      ),
    );
    if (mounted) {
      _load();
    }
  }

  void _view(PlanMeal meal) {
    Navigator.of(context).push(RecipeDetailPage.route(meal.recipe));
  }

  Future<void> _edit(MealPlanSummary plan) async {
    final result = await Navigator.of(
      context,
    ).push(EditPlanPage.route(plan: plan));
    if (!mounted || result == null) {
      return;
    }
    final warning = result.warning;
    if (warning != null) {
      showMealPlanMessage(context, warning);
    }
    _load();
  }

  Future<void> _delete(MealPlanSummary plan) async {
    final confirmed = await confirmDeletePlan(context, plan);
    if (!confirmed || !mounted) {
      return;
    }
    setState(() => _deleting = true);
    try {
      await _api.deletePlan(plan.id);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _deleting = false);
      showMealPlanMessage(context, error.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    final error = _error;
    return Theme(
      data: AppTheme.mobile,
      child: SpoonFeedSecondaryLayout(
        title: _title,
        child: RefreshIndicator(
          color: AppColors.brand,
          onRefresh: _load,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: MealPlanStyle.pageBottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_loading)
                  const MealPlanLoading()
                else if (error != null)
                  MealPlanError(error: error, onRetry: _load)
                else if (detail != null)
                  ..._content(detail),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(MealPlanDetail detail) {
    final plan = detail.plan;
    final notice = detail.error;
    final actions = SpoonFeedActionRow(
      primary: MobileAction(
        'Delete plan',
        _deleting ? null : () => _delete(plan),
        style: MobileActionStyle.destructive,
      ),
      secondary: MobileAction(
        'Edit plan',
        _deleting ? null : () => _edit(plan),
        style: MobileActionStyle.secondary,
      ),
    );
    final days = [
      for (final (index, day) in detail.schedule.indexed)
        KeyedSubtree(
          key: _dayKeys[index],
          child: DayCard(
            day: day,
            onReplace: _deleting ? null : (meal) => _replace(plan, day, meal),
            onView: _view,
          ),
        ),
    ];
    return spaced([
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: spaced([
          Text(
            planDatesLine(plan.startDate, plan.endDate, plan.days),
            style: MobileType.body.style(AppColors.textMuted),
          ),
          Wrap(spacing: 8, runSpacing: 8, children: planTagBadges(plan)),
        ]),
      ),
      if (detail.schedule.length > 1)
        SpoonFeedChipGroup(
          scrollable: true,
          children: [
            for (final (index, day) in detail.schedule.indexed)
              SpoonFeedChip(
                label: 'Day ${day.day}',
                selected: index == _selectedDay,
                onPressed: () => _jumpTo(index),
              ),
          ],
        ),
      if (notice != null)
        Text(notice, style: MobileType.body.style(AppColors.textSecondary)),
      if (days.isEmpty) actions else ...[days.first, actions, ...days.skip(1)],
      const DataNote(),
    ], 12);
  }
}
