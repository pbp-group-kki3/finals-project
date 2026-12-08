import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../models/saved_meal.dart';
import '../services/food_of_the_day_service.dart';
import '../widgets/figma_buttons.dart';
import 'saved_meal_page.dart';

/// Saved meals archive screen matching Figma `Reference For Mobile` (`1147:13174` for empty state).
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
    return Theme(
      data: AppTheme.mobile,
      child: SpoonFeedSecondaryLayout(
        title: 'Saved meals',
        child: FutureBuilder<List<SavedMeal>>(
          future: _savedFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              );
            }

            if (snapshot.hasError) {
              final msg = '${snapshot.error}'.replaceFirst('Exception: ', '');
              return ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  Text(
                    msg,
                    style: MobileType.body.style(AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.gap),
                  SpoonFeedPrimaryButton(
                    label: 'Retry',
                    onPressed: _loadSaved,
                  ),
                  const SizedBox(height: AppSpacing.gap),
                  SpoonFeedSecondaryButton(
                    label: 'Back to today',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              );
            }

            final items = snapshot.data ?? [];
            if (items.isEmpty) {
              return ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 24,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.bgSurface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'No saved meals',
                          style: MobileType.section.style(AppColors.textPrimary),
                        ),
                        const SizedBox(height: AppSpacing.gap),
                        Text(
                          'Your saved meals will appear here.',
                          style: MobileType.body.style(AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.gap),
                  SpoonFeedPrimaryButton(
                    label: 'Back to categories',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              );
            }

            return ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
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
                    padding: const EdgeInsets.only(bottom: AppSpacing.gap),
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
