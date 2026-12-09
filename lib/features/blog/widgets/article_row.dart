import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_controls.dart';
import '../models/blog_article.dart';

/// Compact horizontal article card for Your articles, Latest, and filtered lists.
class ArticleRow extends StatelessWidget {
  const ArticleRow({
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
              final thumbWidth = box.maxWidth < 290 ? 72.0 : 84.0;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.inset,
                children: [
                  SizedBox(
                    width: thumbWidth,
                    child: SpoonFeedImage(
                      image: article.coverImage,
                      placeholderIcon: Icons.local_cafe_outlined,
                      label:
                          article.coverImageLabel ??
                          '${article.topic.label} cover',
                      aspectRatio: 1,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpacing.micro,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    article.topic.label.toUpperCase(),
                                    style: MobileType.eyebrow.style(
                                      AppColors.brand,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    article.title,
                                    style: MobileType.titleBold.style(),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            SpoonFeedCollectionButton.favorite(
                              selected: isSaved,
                              label: isSaved
                                  ? 'Remove ${article.title} from saved articles'
                                  : 'Save ${article.title}',
                              onPressed: onToggleSave,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'By ${article.authorName}',
                          style: MobileType.metadata.style(
                            AppColors.textSecondary,
                          ),
                        ),
                        if (article.displaySummary.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.micro),
                          Text(
                            article.displaySummary,
                            style: MobileType.body.style(
                              AppColors.textSecondary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.gap),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: AppSpacing.micro,
                          children: [
                            Flexible(
                              child: Text(
                                'Read article',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: MobileType.control.style(
                                  AppColors.brand,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward,
                              size: 14,
                              color: AppColors.brand,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
