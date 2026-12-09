import 'package:flutter/material.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../controllers/blog_controller.dart';
import '../models/blog_article.dart';
import 'article_row.dart';
import 'blog_feedback.dart';

/// Reusable saved-articles collection view exposed for Profile or Blog integration.
///
/// Renders either the user's saved articles using [ArticleRow] or the shared
/// [SpoonFeedEmptyState] when no articles have been saved yet.
class SavedArticlesList extends StatelessWidget {
  const SavedArticlesList({
    super.key,
    required this.controller,
    required this.onReadArticle,
    this.onExploreBlog,
    this.onRequireAuth,
  });

  final BlogController controller;
  final ValueChanged<BlogArticle> onReadArticle;
  final VoidCallback? onExploreBlog;
  final VoidCallback? onRequireAuth;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (!controller.isAuthenticated) {
          return SpoonFeedAuthenticationRequired(
            heading: 'Sign in to view saved articles',
            description:
                'Save articles with the heart icon to build your reading list.',
            icon: Icons.favorite_border,
            onLogin: onRequireAuth ?? () {},
            onSignUp: onRequireAuth ?? () {},
          );
        }

        final saved = controller.savedArticles;
        if (saved.isEmpty) {
          return SpoonFeedEmptyState(
            icon: Icons.favorite_border,
            heading: 'No saved articles yet',
            description:
                'Tap the heart on any article to keep it here for quick reading later.',
            primary: onExploreBlog != null
                ? MobileAction('Browse articles', onExploreBlog)
                : null,
          );
        }

        return ResponsiveGrid(
          minItemWidth: 340,
          spacing: AppSpacing.inset,
          children: [
            for (final article in saved)
              ArticleRow(
                article: article,
                isSaved: true,
                onRead: () => onReadArticle(article),
                onToggleSave: () =>
                    blogAction(context, () => controller.saveHeart(article.id)),
              ),
          ],
        );
      },
    );
  }
}
