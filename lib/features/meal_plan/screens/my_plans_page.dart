import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../../profiles/models/user_profile.dart';
import '../../profiles/screens/preferences_page.dart';
import '../../profiles/services/profile_service.dart';
import '../models/meal_plan.dart';
import '../models/plan_form_options.dart';
import '../services/meal_plan_api.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/meal_plan_style.dart';
import '../widgets/status_views.dart';
import 'create_plan_page.dart';
import 'plan_detail_page.dart';

class MyPlansPage extends StatefulWidget {
  const MyPlansPage({super.key});

  static const String routeName = '/meal-plan/plans';

  static Route<void> route() {
    return MaterialPageRoute<void>(
      settings: const RouteSettings(name: routeName),
      builder: (_) => const MyPlansPage(),
    );
  }

  static void open(BuildContext context) {
    var found = false;
    Navigator.of(context).popUntil((route) {
      if (route.settings.name == routeName) {
        found = true;
      }
      return found || route.isFirst;
    });
    if (!found) {
      Navigator.of(context).push(route());
    }
  }

  @override
  State<MyPlansPage> createState() => _MyPlansPageState();
}

class _MyPlansPageState extends State<MyPlansPage> {
  late final MealPlanApi _api = MealPlanApi(context.read<CookieRequest>());

  List<MealPlanSummary> _plans = const [];
  PlanFormOptions? _profile;
  bool _loading = true;
  bool _openingPreferences = false;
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
      final plans = await _api.fetchPlans();
      PlanFormOptions? profile;
      if (plans.isEmpty) {
        try {
          profile = await _api.fetchFormOptions();
        } on ApiException {
          profile = null;
        }
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _plans = plans;
        _profile = profile;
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

  void _browseRecipes() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _create() async {
    await Navigator.of(context).push(CreatePlanPage.route());
    if (mounted) {
      _load();
    }
  }

  Future<void> _editPreferences() async {
    setState(() => _openingPreferences = true);
    final UserProfile profile;
    try {
      profile = await ProfileService(
        context.read<CookieRequest>(),
      ).fetchProfile();
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _openingPreferences = false);
      showMealPlanMessage(
        context,
        error is ProfileApiException
            ? error.message
            : 'Unable to load your profile.',
        error: true,
      );
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() => _openingPreferences = false);
    final updated = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(
        builder: (_) => PreferencesPage(initialProfile: profile),
      ),
    );
    if (updated != null && mounted) {
      _load();
    }
  }

  Future<void> _open(MealPlanSummary plan) async {
    await Navigator.of(
      context,
    ).push(PlanDetailPage.route(planId: plan.id, name: plan.name));
    if (mounted) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Theme(
      data: AppTheme.mobile,
      child: SpoonFeedSecondaryLayout(
        title: 'My plans',
        child: RefreshIndicator(
          color: AppColors.brand,
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.only(bottom: MealPlanStyle.pageBottom),
            children: spaced([
              Text(
                "Plans built from your diet and goals. Open one to see each day, or swap any meal you don't like.",
                style: MobileType.body.style(AppColors.textMuted),
              ),
              ButtonPair(
                first: MealPlanButton(
                  label: 'Browse recipes',
                  tone: MealPlanButtonTone.secondary,
                  onPressed: _browseRecipes,
                ),
                second: MealPlanButton(
                  label: 'Create meal plan',
                  onPressed: _create,
                ),
              ),
              if (_loading)
                const MealPlanLoading()
              else if (error != null)
                MealPlanError(error: error, onRetry: _load)
              else if (_plans.isEmpty) ...[
                _ProfileStrip(
                  options: _profile,
                  onEditPreferences: _openingPreferences
                      ? null
                      : _editPreferences,
                ),
                const SpoonFeedEmptyState(
                  heading: 'No meal plans yet',
                  description: 'Create a plan to organize your meals.',
                ),
              ] else ...[
                for (final plan in _plans)
                  PlanCard(plan: plan, onTap: () => _open(plan)),
                NewPlanTile(onTap: _create),
              ],
              const DataNote(),
            ]),
          ),
        ),
      ),
    );
  }
}

class _ProfileStrip extends StatelessWidget {
  const _ProfileStrip({required this.options, this.onEditPreferences});

  final PlanFormOptions? options;
  final VoidCallback? onEditPreferences;

  @override
  Widget build(BuildContext context) {
    final values = options;
    final diets = values == null
        ? const <String>[]
        : labelsFor(values.diets, values.defaults.diets);
    final allergies = values == null
        ? const <String>[]
        : labelsFor(values.allergies, values.defaults.allergies);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Plans use your profile',
                style: MobileType.metadata.style(AppColors.textMuted),
              ),
              for (final diet in diets) MealPlanBadge(diet, success: true),
              Text(
                allergies.isEmpty ? 'No allergies set' : allergies.join(', '),
                style: MobileType.metadata.style(AppColors.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: MealPlanStyle.gap),
          LinkText('Edit preferences →', onTap: onEditPreferences),
        ],
      ),
    );
  }
}
