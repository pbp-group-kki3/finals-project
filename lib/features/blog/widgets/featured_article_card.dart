import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_controls.dart';
import '../models/blog_article.dart';

/// Cohesive vertical card for the Featured article on the Blog landing screen.
class FeaturedArticleCard extends StatelessWidget {
  const FeaturedArticleCard({
    super.key,
    required this.article,
    required this.isSaved,
    required this.onRead,
    required this.onToggleSave,
  });

  final BlogArticle article;
  final bool isSaved;
  final VoidCallback onRead;
  final VoidCallback onToggleSave;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onRead,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.inset),
          child: LayoutBuilder(
            builder: (context, box) {
              final imageSlot = Stack(
                children: [
                  SpoonFeedImage(
                    image: article.coverImage,
                    placeholderIcon: Icons.local_cafe_outlined,
                    label:
                        article.coverImageLabel ??
                        '${article.topic.label} cover',
                    aspectRatio: 16 / 10,
                  ),
                  PositionedDirectional(
                    top: AppSpacing.gap,
                    end: AppSpacing.gap,
                    child: SpoonFeedCollectionButton.favorite(
                      selected: isSaved,
                      label: isSaved
                          ? 'Remove ${article.title} from saved articles'
                          : 'Save ${article.title}',
                      onPressed: onToggleSave,
                    ),
                  ),
                ],
              );

              final details = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    article.topic.label.toUpperCase(),
                    style: MobileType.eyebrow.style(AppColors.brand),
                  ),
                  const SizedBox(height: AppSpacing.micro),
                  Text(
                    article.title,
                    style: MobileType.editorialHeading.style(),
                  ),
                  const SizedBox(height: AppSpacing.micro),
                  Text(
                    'By ${article.authorName}',
                    style: MobileType.metadata.style(AppColors.textSecondary),
                  ),
                  if (article.displaySummary.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.iconGap),
                    Text(
                      article.displaySummary,
                      style: MobileType.body.style(AppColors.textSecondary),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.inset),
                  SizedBox(
                    width: double.infinity,
                    child: MobileAction('Read article', onRead),
                  ),
                ],
              );

              if (box.maxWidth >= 560) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.section,
                  children: [
                    SizedBox(width: 280, child: imageSlot),
                    Expanded(child: details),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  imageSlot,
                  const SizedBox(height: AppSpacing.inset),
                  details,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
