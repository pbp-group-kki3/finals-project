import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/saved_meal.dart';
import '../services/food_of_the_day_service.dart';
import '../widgets/spoonfeed_header.dart';
import '../widgets/figma_buttons.dart';
import 'saved_meal_page.dart';

/// Archive list of the signed-in user's saved meal snapshots leading to MB48.
class SavedMealsListPage extends StatefulWidget {
  const SavedMealsListPage({super.key});

  @override
  State<SavedMealsListPage> createState() => _SavedMealsListPageState();
}

class _SavedMealsListPageState extends State<SavedMealsListPage> {
  late Future<List<SavedMeal>> _savedFuture;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  void _loadSaved() {
    final request = context.read<CookieRequest>();
    final service = FoodOfTheDayService(request);
    setState(() {
      _savedFuture = service.fetchSavedMeals().then((result) {
        if (result.success && result.data != null) {
          return result.data!;
        }
        throw Exception(result.message ?? 'Could not load saved meals.');
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: const SpoonFeedHeader(),
      body: FutureBuilder<List<SavedMeal>>(
        future: _savedFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            );
          }

          if (snapshot.hasError) {
            final msg = '${snapshot.error}'.replaceFirst('Exception: ', '');
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Saved meals',
                    style: AppTypography.h2Serif(color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    msg,
                    style: AppTypography.body(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  SpoonFeedPrimaryButton(
                    label: 'Retry',
                    onPressed: _loadSaved,
                  ),
                  const SizedBox(height: 16),
                  SpoonFeedSecondaryButton(
                    label: 'Back to today\'s meal',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            );
          }

          final items = snapshot.data ?? [];
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Saved meals',
                style: AppTypography.h2Serif(color: AppColors.textPrimary),
              ),
              const SizedBox(height: 16),
              if (items.isEmpty) ...[
                Text(
                  'You haven\'t saved any daily meals yet.',
                  style: AppTypography.body(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
              ] else ...[
                ...items.map((item) {
                  final snap = item.snapshot;
                  final parts = <String>[];
                  if (snap?.readyInMinutes != null) {
                    parts.add('${snap!.readyInMinutes} min');
                  }
                  if (snap?.servings != null) {
                    parts.add('Serves ${snap!.servings}');
                  }
                  if (snap?.calories != null) {
                    parts.add('${snap!.calories} kcal');
                  }
                  final detail = parts.isNotEmpty
                      ? parts.join(' · ')
                      : 'Saved recipe snapshot';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: MobileListItem(
                      title: item.recipeTitle,
                      detail: detail,
                      onTap: () async {
                        final removed = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SavedMealPage(savedMeal: item),
                          ),
                        );
                        if (removed == true && mounted) {
                          _loadSaved();
                        }
                      },
                    ),
                  );
                }),
              ],
              SpoonFeedSecondaryButton(
                label: 'Back to today\'s meal',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          );
        },
      ),
    );
  }
}
