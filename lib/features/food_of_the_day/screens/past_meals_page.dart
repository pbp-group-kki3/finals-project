import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../models/past_meal_item.dart';
import '../services/food_of_the_day_service.dart';
import '../widgets/figma_buttons.dart';
import 'recipe_detail_page.dart';

/// Archive screen matching Figma `Reference For Mobile` (`1147:13239 — Past meals`).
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
    return Theme(
      data: AppTheme.mobile,
      child: SpoonFeedSecondaryLayout(
        title: 'Past meals',
        child: FutureBuilder<List<PastMealItem>>(
          future: _pastMealsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              );
            }

            if (snapshot.hasError) {
              return ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  Text(
                    '${snapshot.error}'.replaceFirst('Exception: ', ''),
                    style: MobileType.body.style(AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.gap),
                  SpoonFeedPrimaryButton(
                    label: 'Retry',
                    onPressed: () {
                      setState(() {
                        _pastMealsFuture = _fetchPastMeals();
                      });
                    },
                  ),
                  const SizedBox(height: AppSpacing.gap),
                  SpoonFeedSecondaryButton(
                    label: 'Back to today',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              );
            }

            final meals = snapshot.data ?? [];
            return ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                if (meals.isEmpty) ...[
                  Text(
                    'No past meals in the archive yet.',
                    style: MobileType.body.style(AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.gap),
                ] else ...[
                  ...meals.map((meal) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.gap),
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
                  label: 'Back to today',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
