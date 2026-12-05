import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/recipe_detail.dart';

/// Instructions / Steps panel matching Figma MB14 & MB48.
class InstructionsPanel extends StatelessWidget {
  final RecipeDetail recipe;

  const InstructionsPanel({
    super.key,
    required this.recipe,
  });

  Future<void> _openSourceUrl(BuildContext context) async {
    final uri = Uri.tryParse(recipe.sourceUrl);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open original recipe link.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgCanvas,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Steps',
            style: AppTypography.title(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          if (recipe.instructions.isNotEmpty)
            ...List.generate(recipe.instructions.length, (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  '${index + 1}.  ${recipe.instructions[index]}',
                  style: AppTypography.bodySmall(color: AppColors.textMuted),
                ),
              );
            })
          else ...[
            Text(
              'This recipe has no step-by-step instructions on Spoonacular.',
              style: AppTypography.bodySmall(color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => _openSourceUrl(context),
              child: Text(
                'Read the steps on the original recipe  →',
                style: AppTypography.label(color: AppColors.textBrand),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
