import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../models/recipe_detail.dart';

/// Steps panel matching Figma `Reference For Mobile` (`1147:11235` / `1147:12286`).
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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.bgCanvas,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Steps',
            style: MobileType.control.style(AppColors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.gap),
          if (recipe.instructions.isNotEmpty)
            ...List.generate(recipe.instructions.length, (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.gap),
                child: Text(
                  '${index + 1}.  ${recipe.instructions[index]}',
                  style: MobileType.body.style(AppColors.textMuted),
                ),
              );
            })
          else ...[
            Text(
              'This recipe has no step-by-step instructions on Spoonacular.',
              style: MobileType.body.style(AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.gap),
            InkWell(
              onTap: () => _openSourceUrl(context),
              child: Text(
                'Read the steps on the original recipe  →',
                style: MobileType.control.style(AppColors.textBrand),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
