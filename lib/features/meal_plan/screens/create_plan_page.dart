import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_chips.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../models/meal_plan.dart';
import '../models/plan_form_options.dart';
import '../services/meal_plan_api.dart';
import '../utils/formatters.dart';
import '../utils/plan_validation.dart';
import '../widgets/fields.dart';
import '../widgets/meal_plan_style.dart';
import '../widgets/status_views.dart';
import 'diet_picker_sheet.dart';
import 'plan_detail_page.dart';

class CreatePlanPage extends StatefulWidget {
  const CreatePlanPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute<void>(builder: (_) => const CreatePlanPage());
  }

  @override
  State<CreatePlanPage> createState() => _CreatePlanPageState();
}

class _CreatePlanPageState extends State<CreatePlanPage> {
  late final MealPlanApi _api = MealPlanApi(context.read<CookieRequest>());

  final TextEditingController _name = TextEditingController();
  final TextEditingController _days = TextEditingController();
  final TextEditingController _calories = TextEditingController();

  PlanFormOptions? _options;
  DateTime _startDate = DateTime.now();
  List<String> _diets = const [];
  List<String> _allergies = const [];
  bool _includeSnack = false;

  bool _loading = true;
  bool _saving = false;
  ApiException? _loadError;
  Map<String, String> _errors = const {};
  String? _formError;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  @override
  void dispose() {
    _name.dispose();
    _days.dispose();
    _calories.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final options = await _api.fetchFormOptions();
      if (!mounted) {
        return;
      }
      setState(() {
        _options = options;
        _startDate = options.defaults.startDate;
        _days.text = '${options.days.defaultValue}';
        _diets = [...options.defaults.diets];
        _allergies = [...options.defaults.allergies];
        _includeSnack = options.defaults.includeSnack;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadError = error;
        _loading = false;
      });
    }
  }

  void _clearError(String field) {
    if (_errors.containsKey(field)) {
      setState(() => _errors = {..._errors}..remove(field));
    }
  }

  Future<void> _pickDate() async {
    final picked = await showPlanDatePicker(
      context: context,
      initialDate: _startDate,
    );
    if (picked != null && mounted) {
      setState(() => _startDate = picked);
      _clearError('start_date');
    }
  }

  Future<void> _pickDiets(PlanFormOptions options) async {
    final picked = await showDietPicker(
      context,
      choices: options.diets,
      selected: _diets,
    );
    if (picked != null && mounted) {
      setState(() => _diets = picked);
      _clearError('diet');
    }
  }

  void _toggleAllergy(String key) {
    setState(() {
      _allergies = _allergies.contains(key)
          ? [
              for (final item in _allergies)
                if (item != key) item,
            ]
          : [..._allergies, key];
    });
    _clearError('allergies');
  }

  Future<void> _submit(PlanFormOptions options) async {
    FocusScope.of(context).unfocus();
    final errors = validatePlanInput(
      name: _name.text,
      days: _days.text,
      calorieGoal: _calories.text,
      diets: _diets,
      dayRange: options.days,
      calorieRange: options.calorieGoal,
    );
    if (errors.isNotEmpty) {
      setState(() {
        _errors = errors;
        _formError = null;
      });
      showMealPlanMessage(
        context,
        ApiException.checkFieldsMessage,
        error: true,
      );
      return;
    }
    final draft = PlanDraft(
      name: _name.text.trim(),
      startDate: _startDate,
      days: int.parse(_days.text.trim()),
      diets: _diets,
      allergies: _allergies,
      includeSnack: _includeSnack,
      calorieGoal: int.tryParse(_calories.text.trim()),
    );
    setState(() {
      _saving = true;
      _errors = const {};
      _formError = null;
    });
    try {
      final result = await _api.createPlan(draft);
      if (!mounted) {
        return;
      }
      final warning = result.warning;
      if (warning != null) {
        showMealPlanMessage(context, warning);
      }
      Navigator.of(context).pushReplacement(
        PlanDetailPage.route(planId: result.plan.id, name: result.plan.name),
      );
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      final fieldErrors = firstErrors(error.fieldErrors);
      setState(() {
        _saving = false;
        _errors = fieldErrors;
        _formError = fieldErrors.isEmpty
            ? error.message
            : unmatchedError(fieldErrors);
      });
      showMealPlanMessage(
        context,
        _formError ?? ApiException.checkFieldsMessage,
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = _options;
    final loadError = _loadError;
    return Theme(
      data: AppTheme.mobile,
      child: Scaffold(
        bottomNavigationBar: SpoonFeedWorkflowActions(
          primary: MobileAction(
            _saving ? 'Creating plan…' : 'Create plan',
            options == null || _saving ? null : () => _submit(options),
          ),
          secondary: MobileAction(
            'Cancel',
            _saving ? null : () => Navigator.of(context).maybePop(),
            style: MobileActionStyle.secondary,
          ),
        ),
        body: SpoonFeedSecondaryLayout(
          title: 'Create a meal plan',
          child: ListView(
            padding: const EdgeInsets.only(bottom: MealPlanStyle.pageBottom),
            children: spaced([
              Text(
                "Spoonacular picks the recipes. Allergy filters use Spoonacular's labels, so always check the recipe too.",
                style: MobileType.body.style(AppColors.textMuted),
              ),
              if (_loading)
                const MealPlanLoading()
              else if (loadError != null)
                MealPlanError(error: loadError, onRetry: _loadOptions)
              else if (options != null)
                _buildForm(options),
              const DataNote(),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(PlanFormOptions options) {
    final formError = _formError;
    final dietLabels = labelsFor(options.diets, _diets);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: spaced([
          MealPlanTextField(
            label: 'Plan name',
            controller: _name,
            hint: 'e.g. Green week',
            error: _errors['name'],
            onChanged: (_) => _clearError('name'),
          ),
          TapField(
            label: 'Start date',
            value: formatNumericDate(_startDate),
            error: _errors['start_date'],
            onTap: _saving ? null : _pickDate,
          ),
          MealPlanTextField(
            label: 'Number of days',
            controller: _days,
            number: true,
            helper: 'Between ${options.days.min} and ${options.days.max} days.',
            error: _errors['days'],
            onChanged: (_) => _clearError('days'),
          ),
          TapField(
            label: 'Diet',
            value: dietLabels.isEmpty ? 'No preference' : dietLabels.join(', '),
            caret: true,
            placeholder: dietLabels.isEmpty,
            error: _errors['diet'],
            onTap: _saving ? null : () => _pickDiets(options),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FieldLabel('Allergies and intolerances'),
              const SizedBox(height: MealPlanStyle.gap),
              Wrap(
                spacing: AppSpacing.iconGap,
                children: [
                  for (final choice in visibleAllergies(
                    options.allergies,
                    _allergies,
                  ))
                    SpoonFeedChip(
                      label: choice.label,
                      selected: _allergies.contains(choice.key),
                      onPressed: _saving
                          ? null
                          : () => _toggleAllergy(choice.key),
                    ),
                ],
              ),
              if (_errors['allergies'] case final message?) ...[
                const SizedBox(height: MealPlanStyle.gap),
                Text(
                  message,
                  style: MobileType.secondary.style(AppColors.danger),
                ),
              ],
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: MealPlanCheckbox(
              label: 'Include a snack every day',
              value: _includeSnack,
              onChanged: (value) => setState(() => _includeSnack = value),
            ),
          ),
          MealPlanTextField(
            label: 'Daily calorie goal (optional)',
            controller: _calories,
            hint: 'e.g. 2000',
            number: true,
            helper:
                'Leave empty to use the target from your profile, or 2,000 kcal if you have none.',
            error: _errors['calorie_goal'],
            onChanged: (_) => _clearError('calorie_goal'),
          ),
          if (formError != null)
            Text(formError, style: MobileType.body.style(AppColors.danger)),
        ], 12),
      ),
    );
  }
}
