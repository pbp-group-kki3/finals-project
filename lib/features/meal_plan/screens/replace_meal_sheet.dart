import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../models/meal_plan.dart';
import '../models/recipe.dart';
import '../services/meal_plan_api.dart';
import '../utils/formatters.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/meal_plan_style.dart';
import '../widgets/sheets.dart';
import '../widgets/status_views.dart';

Future<ReplacedMeal?> showReplaceMealSheet(
  BuildContext context, {
  required MealPlanApi api,
  required MealPlanSummary plan,
  required PlanDay day,
  required PlanMeal meal,
}) {
  return showMealPlanSheet<ReplacedMeal>(
    context: context,
    builder: (_) =>
        ReplaceMealSheet(api: api, plan: plan, day: day, meal: meal),
  );
}

class ReplaceMealSheet extends StatefulWidget {
  const ReplaceMealSheet({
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

  @override
  State<ReplaceMealSheet> createState() => _ReplaceMealSheetState();
}

class _ReplaceMealSheetState extends State<ReplaceMealSheet> {
  ReplacementChoices? _choices;
  int _round = 0;
  bool _loading = true;
  ApiException? _error;
  int? _choosing;
  String? _chooseError;

  @override
  void initState() {
    super.initState();
    _load(0);
  }

  Future<void> _load(int round) async {
    setState(() {
      _loading = true;
      _error = null;
      _chooseError = null;
    });
    try {
      final choices = await widget.api.fetchReplacements(
        widget.plan.id,
        widget.meal.id,
        round: round,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _choices = choices;
        _round = round;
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

  Future<void> _choose(ReplacementOption option) async {
    setState(() {
      _choosing = option.recipe.id;
      _chooseError = null;
    });
    try {
      final replaced = await widget.api.replaceMeal(
        widget.plan.id,
        widget.meal.id,
        option.recipe.id,
      );
      if (mounted) {
        Navigator.of(context).pop(replaced);
      }
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _choosing = null;
        _chooseError = error.message;
      });
    }
  }

  String _subtitle(RecipeSummary current) {
    final calories = current.calories;
    final fits = [
      ...widget.plan.dietLabels,
      if (calories != null) 'about ${caloriesLabel(calories)}',
    ];
    final intro =
        'Day ${widget.day.day} · ${formatWeekdayDate(widget.day.date)}. '
        'Pick another recipe that fits your plan';
    return fits.isEmpty ? '$intro.' : '$intro (${fits.join(', ')}).';
  }

  @override
  Widget build(BuildContext context) {
    final choices = _choices;
    final current = choices?.current ?? widget.meal.recipe;
    final error = _error;
    final chooseError = _chooseError;
    final canRefresh =
        !_loading && _choosing == null && (choices?.nextRound ?? 0) > _round;
    return SheetFrame(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: spaced([
            Text(
              'Replace ${widget.meal.slotLabel.toLowerCase()}',
              style: MobileType.section.style(),
            ),
            Text(
              _subtitle(current),
              style: MobileType.body.style(AppColors.textMuted),
            ),
          ]),
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.bgSubtle,
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Current meal',
                style: MobileType.metadata.style(AppColors.textMuted),
              ),
              const SizedBox(height: 4),
              Text(currentMealLine(current), style: MobileType.control.style()),
            ],
          ),
        ),
        if (_loading)
          const MealPlanLoading()
        else if (error != null)
          MealPlanError(error: error, onRetry: () => _load(_round))
        else if (choices != null && choices.options.isEmpty)
          Text(
            "We couldn't find another recipe for this meal right now.",
            style: MobileType.body.style(AppColors.textSecondary),
          )
        else if (choices != null)
          for (final option in choices.options)
            ReplaceOptionCard(
              option: option,
              busy: _choosing == option.recipe.id,
              onChoose: _choosing == null ? () => _choose(option) : null,
            ),
        if (chooseError != null)
          Text(chooseError, style: MobileType.body.style(AppColors.danger)),
        Row(
          children: [
            Expanded(
              child: MealPlanButton(
                label: 'Show other options ↻',
                tone: MealPlanButtonTone.ghost,
                onPressed: canRefresh
                    ? () => _load(choices?.nextRound ?? _round)
                    : null,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: MealPlanButton(
                label: 'Cancel',
                tone: MealPlanButtonTone.secondary,
                onPressed: _choosing == null
                    ? () => Navigator.of(context).pop()
                    : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
