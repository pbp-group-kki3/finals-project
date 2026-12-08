import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_type.dart';
import '../services/meal_plan_api.dart';
import 'buttons.dart';
import 'meal_plan_style.dart';

const String dataNoteText =
    "Recipe data from Spoonacular. Always check a recipe's ingredients if you have an allergy.";

const String footerText =
    '© 2026 PBP Kelompok 3 KKI. Fakultas Ilmu Komputer, Universitas Indonesia.';

class MealPlanLoading extends StatelessWidget {
  const MealPlanLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 32),
      child: Center(child: CircularProgressIndicator(color: AppColors.brand)),
    );
  }
}

class MealPlanError extends StatelessWidget {
  const MealPlanError({super.key, required this.error, required this.onRetry});

  final ApiException error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          error.message,
          style: MobileType.body.style(AppColors.textSecondary),
        ),
        const SizedBox(height: MealPlanStyle.gap),
        MealPlanButton(label: 'Retry', onPressed: onRetry),
      ],
    );
  }
}

class DataNote extends StatelessWidget {
  const DataNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      dataNoteText,
      style: MobileType.metadata.style(AppColors.textTertiary),
    );
  }
}

class MealPlanFooter extends StatelessWidget {
  const MealPlanFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Text(
        footerText,
        style: MobileType.secondary.style(AppColors.textSecondary),
      ),
    );
  }
}

void showMealPlanMessage(
  BuildContext context,
  String message, {
  bool error = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.danger : null,
      ),
    );
}
