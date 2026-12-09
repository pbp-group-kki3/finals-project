import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import '../../features/blog/controllers/blog_controller.dart';
import 'mobile_layouts.dart';
import 'mobile_navigation.dart';
import '../../features/main/screens/discover_page.dart';
import '../../features/food_of_the_day/screens/food_of_the_day_page.dart';
import '../../features/food_of_the_day/widgets/login_prompt_dialog.dart';
import '../../features/meal_plan/screens/meal_plan_page.dart';
import '../../features/comparison/screens/comparison_page.dart';
import '../../features/blog/screens/blog_page.dart';
import '../../features/profiles/screens/profile_page.dart';
import '../../features/profiles/services/profile_service.dart';

enum SecondaryDestination { foodOfTheDay, comparison }

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  /// Open a secondary page from a widget inside the shared shell.
  static void openSecondary(
    BuildContext context,
    SecondaryDestination destination,
  ) => context.findAncestorStateOfType<_AppShellState>()!._open(destination);

  /// Switch to a primary tab from a widget inside the shared shell.
  static void selectPrimary(
    BuildContext context,
    PrimaryDestination destination,
  ) => context.findAncestorStateOfType<_AppShellState>()!._select(destination);

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  PrimaryDestination _primary = PrimaryDestination.discovery;
  SecondaryDestination? _secondary;
  bool _checkingAccess = false;

  Future<bool> _requireLogin(String message) async {
    if (_checkingAccess) return false;
    _checkingAccess = true;
    try {
      final request = context.read<CookieRequest>();
      if (await ProfileService(request).checkSession()) return mounted;
      if (!mounted) return false;
      final signedIn = await promptFoodOfTheDayLogin(
        context,
        description: message,
      );
      return mounted && signedIn && request.loggedIn;
    } finally {
      _checkingAccess = false;
    }
  }

  Future<void> _select(PrimaryDestination destination) async {
    if (destination == PrimaryDestination.mealPlan &&
        !await _requireLogin('Log in to open Meal Plan.')) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _primary = destination;
      _secondary = null;
    });
  }

  Future<void> _open(SecondaryDestination destination) async {
    if (destination == SecondaryDestination.foodOfTheDay &&
        !await _requireLogin('Log in to see the full recipe.')) {
      return;
    }
    if (!mounted) return;
    setState(() => _secondary = destination);
  }

  @override
  Widget build(BuildContext context) {
    final secondary = _secondary;
    return PopScope(
      canPop: secondary == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && secondary != null) _select(_primary);
      },
      child: SpoonFeedPrimaryLayout(
        selected: _primary,
        onSelected: _select,
        child: IndexedStack(
          index: secondary == null
              ? _primary.index
              : PrimaryDestination.values.length + secondary.index,
          children: [
            const DiscoverPage(),
            if (_primary == PrimaryDestination.mealPlan)
              const MealPlanPage()
            else
              const SizedBox.shrink(),
            BlogPage(controller: context.read<BlogController?>()),
            ProfilePage(
              onNavigateToDiscover: () => _select(PrimaryDestination.discovery),
            ),
            // This feature supplies explicit ListView padding. Reserve the floating bar
            // inset here so the last row remains reachable without changing the page.
            if (secondary == SecondaryDestination.foodOfTheDay)
              SafeArea(
                top: false,
                child: FoodOfTheDayPage(
                  onBrowseRecipes: () => _select(PrimaryDestination.mealPlan),
                ),
              )
            else
              const SizedBox.shrink(),
            const ComparisonPage(),
          ],
        ),
      ),
    );
  }
}
