import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/past_meal_item.dart';
import '../services/food_of_the_day_service.dart';
import '../widgets/spoonfeed_header.dart';
import '../widgets/figma_buttons.dart';
import 'recipe_detail_page.dart';

/// Archive screen of past featured meals matching Figma MB42 (`MB42 — Featured meal archive`).
class PastMealsPage extends StatefulWidget {
  final List<PastMealItem>? initialPastMeals;

  const PastMealsPage({super.key, this.initialPastMeals});

  @override
  State<PastMealsPage> createState() => _PastMealsPageState();
}

class _PastMealsPageState extends State<PastMealsPage> {
  late Future<List<PastMealItem>> _pastMealsFuture;

  @override
  void initState() {
    super.initState();
    if (widget.initialPastMeals != null) {
      _pastMealsFuture = Future.value(widget.initialPastMeals);
    } else {
      _pastMealsFuture = _fetchPastMeals();
    }
  }

  Future<List<PastMealItem>> _fetchPastMeals() async {
    final request = context.read<CookieRequest>();
    final service = FoodOfTheDayService(request);
    final result = await service.fetchTodayAndPastMeals();
    if (result.success && result.data != null) {
      return result.data!.pastMeals;
    }
    throw Exception(result.message ?? 'Failed to load past meals.');
  }

  String _formatDate(String rawDate) {
    try {
      final parsed = DateTime.parse(rawDate);
      const months = [
        'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December',
      ];
      return '${parsed.day} ${months[parsed.month - 1]}';
    } catch (_) {
      return rawDate;
    }
  }

  String _buildDetailLine(PastMealItem meal) {
    final parts = <String>[_formatDate(meal.date)];
    if (meal.readyInMinutes != null) {
      parts.add('${meal.readyInMinutes} min');
    }
    if (meal.servings != null) {
      parts.add('Serves ${meal.servings}');
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: const SpoonFeedHeader(),
      body: FutureBuilder<List<PastMealItem>>(
        future: _pastMealsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            );
          }

          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Past meals',
                    style: AppTypography.h2Serif(color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${snapshot.error}'.replaceFirst('Exception: ', ''),
                    style: AppTypography.body(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  SpoonFeedPrimaryButton(
                    label: 'Retry',
                    onPressed: () {
                      setState(() {
                        _pastMealsFuture = _fetchPastMeals();
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  SpoonFeedSecondaryButton(
                    label: "Back to today's meal",
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            );
          }

          final meals = snapshot.data ?? [];
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Past meals',
                style: AppTypography.h2Serif(color: AppColors.textPrimary),
              ),
              const SizedBox(height: 16),
              if (meals.isEmpty) ...[
                Text(
                  'No past meals in the archive yet.',
                  style: AppTypography.body(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
              ] else ...[
                ...meals.map((meal) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: MobileListItem(
                      title: meal.title ?? 'Featured meal #${meal.id}',
                      detail: _buildDetailLine(meal),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RecipeDetailPage(mealId: meal.id),
                          ),
                        );
                      },
                    ),
                  );
                }),
              ],
              SpoonFeedSecondaryButton(
                label: "Back to today's meal",
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          );
        },
      ),
    );
  }
}
