import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_colors.dart';
import '../../features/main/screens/discover_page.dart';
import '../../features/food_of_the_day/screens/food_of_the_day_page.dart';
import '../../features/meal_plan/screens/meal_plan_page.dart';
import '../../features/comparison/screens/comparison_page.dart';
import '../../features/blog/screens/blog_page.dart';
import '../../features/profiles/screens/profile_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  late final List<Widget> _pages = [
    const DiscoverPage(),
    FoodOfTheDayPage(onBrowseRecipes: () => _selectPage(2)),
    const MealPlanPage(),
    const ComparisonPage(),
    const BlogPage(),
    const ProfilePage(),
  ];

  void _selectPage(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        toolbarHeight: 72,
        backgroundColor: AppColors.bgFeature,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.textOnFeature,
        title: SvgPicture.asset(
          'assets/images/logo.svg',
          height: 38,
          semanticsLabel: 'SpoonFeed',
        ),
        centerTitle: false,
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: AppColors.bgFeature),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: SvgPicture.asset(
                  'assets/images/logo.svg',
                  height: 44,
                  semanticsLabel: 'SpoonFeed',
                ),
              ),
            ),
            _drawerItem(0, Icons.explore, 'Discover'),
            _drawerItem(1, Icons.restaurant, 'Food of the Day'),
            _drawerItem(2, Icons.calendar_today, 'Meal Plan'),
            _drawerItem(3, Icons.compare_arrows, 'Comparison'),
            _drawerItem(4, Icons.article, 'Blog'),
            _drawerItem(5, Icons.person, 'Profile'),
          ],
        ),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectPage,
        backgroundColor: AppColors.bgSurface,
        indicatorColor: AppColors.brandSubtle,
        elevation: 0,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.explore), label: 'Discover'),
          NavigationDestination(icon: Icon(Icons.restaurant), label: 'Daily'),
          NavigationDestination(icon: Icon(Icons.calendar_today), label: 'Plan'),
          NavigationDestination(icon: Icon(Icons.compare_arrows), label: 'Compare'),
          NavigationDestination(icon: Icon(Icons.article), label: 'Blog'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _drawerItem(int index, IconData icon, String label) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      selected: _selectedIndex == index,
      onTap: () {
        _selectPage(index);
        Navigator.pop(context);
      },
    );
  }
}
