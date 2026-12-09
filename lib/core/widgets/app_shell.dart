import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../features/blog/controllers/blog_controller.dart';
import 'mobile_layouts.dart';
import 'mobile_navigation.dart';
import '../../features/main/screens/discover_page.dart';
import '../../features/food_of_the_day/screens/food_of_the_day_page.dart';
import '../../features/meal_plan/screens/meal_plan_page.dart';
import '../../features/comparison/screens/comparison_page.dart';
import '../../features/blog/screens/blog_page.dart';
import '../../features/profiles/screens/profile_page.dart';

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
  bool _dailyVisited = false;

  void _select(PrimaryDestination destination) => setState(() {
    _primary = destination;
    _secondary = null;
  });

  void _open(SecondaryDestination destination) => setState(() {
    _secondary = destination;
    if (destination == SecondaryDestination.foodOfTheDay) _dailyVisited = true;
  });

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
            const MealPlanPage(),
            BlogPage(controller: context.read<BlogController?>()),
            ProfilePage(
              onNavigateToDiscover: () => _select(PrimaryDestination.discovery),
            ),
            // This feature supplies explicit ListView padding. Reserve the floating bar
            // inset here so the last row remains reachable without changing the page.
            if (_dailyVisited)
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
