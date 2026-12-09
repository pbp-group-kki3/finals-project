import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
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
import 'plan_updated_page.dart';

class EditPlanPage extends StatefulWidget {
  const EditPlanPage({super.key, required this.plan});

  final MealPlanSummary plan;

  static Route<PlanSaveResult> route({required MealPlanSummary plan}) {
    return MaterialPageRoute<PlanSaveResult>(
      builder: (_) => EditPlanPage(plan: plan),
    );
  }

  @override
  State<EditPlanPage> createState() => _EditPlanPageState();
}

class _EditPlanPageState extends State<EditPlanPage> {
  static const List<Choice> _snackChoices = [
    Choice('yes', 'Yes'),
    Choice('no', 'No'),
  ];

  late final MealPlanApi _api = MealPlanApi(context.read<CookieRequest>());

  late final TextEditingController _name = TextEditingController(
    text: widget.plan.name,
  );
  late final TextEditingController _days = TextEditingController(
    text: '${widget.plan.days}',
  );
  late final TextEditingController _calories = TextEditingController(
    text: widget.plan.calorieGoal > 0 ? '${widget.plan.calorieGoal}' : '',
  );

  late DateTime _startDate = widget.plan.startDate;
  late List<String> _diets = [...widget.plan.diets];
  late List<String> _allergies = [...widget.plan.allergies];
  late bool _includeSnack = widget.plan.includeSnack;

  PlanFormOptions? _options;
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
      final result = await _api.updatePlan(widget.plan.id, draft);
      if (!mounted) {
        return;
      }
      Navigator.of(
        context,
      ).pushReplacement(PlanUpdatedPage.route(result.plan), result: result);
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
            _saving ? 'Saving changes…' : 'Save changes',
            options == null || _saving ? null : () => _submit(options),
          ),
          secondary: MobileAction(
            'Cancel',
            _saving ? null : () => Navigator.of(context).maybePop(),
            style: MobileActionStyle.secondary,
          ),
        ),
        body: SpoonFeedSecondaryLayout(
          title: 'Edit ${widget.plan.name}',
          child: ListView(
            padding: const EdgeInsets.only(bottom: MealPlanStyle.pageBottom),
            children: spaced([
              if (_loading)
                const MealPlanLoading()
              else if (loadError != null)
                MealPlanError(error: loadError, onRetry: _loadOptions)
              else if (options != null)
                ..._buildFields(options),
            ]),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFields(PlanFormOptions options) {
    final formError = _formError;
    final dietLabels = labelsFor(options.diets, _diets);
    return [
      MealPlanTextField(
        label: 'Plan name',
        controller: _name,
        smallLabel: true,
        muted: true,
        error: _errors['name'],
        onChanged: (_) => _clearError('name'),
      ),
      TapField(
        label: 'Start date',
        value: formatLongDate(_startDate),
        smallLabel: true,
        muted: true,
        error: _errors['start_date'],
        onTap: _saving ? null : _pickDate,
      ),
      MealPlanTextField(
        label: 'Number of days',
        controller: _days,
        number: true,
        smallLabel: true,
        muted: true,
        error: _errors['days'],
        onChanged: (_) => _clearError('days'),
      ),
      TapField(
        label: 'Diet',
        value: dietLabels.isEmpty ? 'No preference' : dietLabels.join(', '),
        smallLabel: true,
        muted: true,
        error: _errors['diet'],
        onTap: _saving ? null : () => _pickDiets(options),
      ),
      MultiChoiceMenuField(
        label: 'Allergies and intolerances',
        choices: options.allergies,
        selected: _allergies,
        smallLabel: true,
        muted: true,
        caret: false,
        enabled: !_saving,
        error: _errors['allergies'],
        onChanged: (value) {
          setState(() => _allergies = value);
          _clearError('allergies');
        },
      ),
      ChoiceMenuField(
        label: 'Include a snack',
        choices: _snackChoices,
        selected: _includeSnack ? 'yes' : 'no',
        placeholderKey: '',
        smallLabel: true,
        muted: true,
        caret: false,
        enabled: !_saving,
        onSelected: (value) => setState(() => _includeSnack = value == 'yes'),
      ),
      MealPlanTextField(
        label: 'Daily calorie goal',
        controller: _calories,
        number: true,
        smallLabel: true,
        muted: true,
        error: _errors['calorie_goal'],
        onChanged: (_) => _clearError('calorie_goal'),
      ),
      if (formError != null)
        Text(formError, style: MobileType.body.style(AppColors.danger)),
    ];
  }
}
