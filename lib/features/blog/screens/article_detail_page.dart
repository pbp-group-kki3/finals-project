import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_controls.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../../profiles/widgets/spoonfed_widgets.dart'
    show showSpoonFeedConfirmDialog, showSpoonFeedSnackBar;
import '../controllers/blog_controller.dart';
import '../models/blog_article.dart';
import '../widgets/comment_composer.dart';
import '../widgets/comment_item.dart';
import '../widgets/delete_article_dialog.dart';
import 'article_form_page.dart';
import '../widgets/blog_feedback.dart';

/// Secondary article detail screen with save heart, management actions,
/// and inline comments/replies.
class ArticleDetailPage extends StatefulWidget {
  const ArticleDetailPage({
    super.key,
    required this.articleId,
    required this.controller,
    this.onRequireAuth,
    this.showSavedBadgeMetadata = false,
    this.snapshot,
  });

  final String articleId;
  final SavedBlogArticle? snapshot;
  final BlogController controller;

  /// Optional future auth hook invoked when a guest triggers a protected action.
  final VoidCallback? onRequireAuth;

  /// Optional label mode matching the Saved article Figma variant.
  final bool showSavedBadgeMetadata;

  @override
  State<ArticleDetailPage> createState() => _ArticleDetailPageState();
}

class _ArticleDetailPageState extends State<ArticleDetailPage> {
  bool _isDeleted = false;
  late final int _openedVersion = widget.controller.sessionVersion;

  void _requireAuthOrRun(String reason, VoidCallback action) {
    if (widget.controller.isAuthenticated) {
      action();
      return;
    }
    if (widget.onRequireAuth != null) {
      widget.onRequireAuth!();
      return;
    }
    showBlogAuthRequiredDialog(context, description: reason);
  }

  Future<void> _handleEdit(BlogArticle article) async {
    final version = widget.controller.sessionVersion;
    await Navigator.of(context).push<BlogArticle>(
      MaterialPageRoute(
        builder: (_) => ArticleFormPage(
          pageTitle: 'Edit article',
          submitLabel: 'Save changes',
          initialArticle: article,
          persist: (d) {
            widget.controller.requireVersion(version);
            return widget.controller.publish(
              article.id,
              d.title,
              d.topic,
              d.summary,
              d.body,
              d.cover,
              d.coverImageLabel,
            );
          },
        ),
      ),
    );
  }

  Future<void> _handleDelete(BlogArticle article) async {
    final version = widget.controller.sessionVersion;
    final confirmed = await showDeleteArticleDialog(
      context,
      articleTitle: article.title,
      removeBookmark:
          widget.controller.canEditArticle(article) &&
          widget.controller.isSaved(article.id),
    );
    if (!confirmed || !mounted || version != widget.controller.sessionVersion) {
      return;
    }
    late ArticleDeleteResult result;
    final deleted = await blogAction(context, () async {
      result = await widget.controller.remove(article.id);
    });
    if (!mounted || !deleted || version != widget.controller.sessionVersion) {
      return;
    }
    final cleanupFailed = result == ArticleDeleteResult.bookmarkCleanupFailed;
    showSpoonFeedSnackBar(
      context,
      cleanupFailed
          ? 'Article deleted. Open Saved articles to remove the remaining copy.'
          : 'Article deleted successfully.',
      isError: cleanupFailed,
    );
    if (widget.controller.online) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _isDeleted = true);
  }

  Future<void> _removeArchivedCopy(SavedBlogArticle snapshot) async {
    final confirmed = await showSpoonFeedConfirmDialog(
      context,
      title: 'Remove saved article?',
      description:
          'The original article is unavailable. Removing this saved copy is permanent.',
      confirmLabel: 'Remove',
    );
    if (!mounted ||
        !confirmed ||
        _openedVersion != widget.controller.sessionVersion) {
      return;
    }
    final removed = await blogAction(
      context,
      () => widget.controller.removeArchivedBookmark(snapshot.id),
    );
    if (!mounted || !removed) return;
    showSpoonFeedSnackBar(context, 'Article removed from Saved.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.mobile,
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final snapshot = widget.snapshot;
          if (snapshot != null &&
              _openedVersion != widget.controller.sessionVersion) {
            return SpoonFeedSecondaryLayout(
              title: 'Saved article',
              onBack: () => Navigator.of(context).pop(),
              child: const Text(
                'Reopen your saved collection to view this article.',
              ),
            );
          }
          final source = widget.controller.findById(widget.articleId);
          final article = snapshot?.content ?? source;
          if (_isDeleted || article == null) {
            return SpoonFeedSecondaryLayout(
              title: 'Blog',
              onBack: () => Navigator.of(context).pop(),
              child: ListView(
                children: [
                  Text(
                    'Article deleted.',
                    style: MobileType.body.style(AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  SizedBox(
                    width: double.infinity,
                    child: MobileAction(
                      'All articles',
                      () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            );
          }

          final archived = snapshot != null && snapshot.sourceSlug == null;
          final isSaved = archived || widget.controller.isSaved(article.id);
          final isOwner =
              source != null && widget.controller.canEditArticle(source);
          final isStaffMod =
              snapshot == null &&
              !isOwner &&
              widget.controller.canDeleteArticle(article);

          final metadata =
              (snapshot != null || widget.showSavedBadgeMetadata) && isSaved
              ? 'SAVED ARTICLE  /  ${article.topic.label.toUpperCase()}'
              : '${article.topic.label.toUpperCase()}  /  BY ${article.authorName.toUpperCase()}';

          return SpoonFeedSecondaryLayout(
            title: article.title,
            metadata: metadata,
            onBack: () => Navigator.of(context).pop(),
            titleAction: SpoonFeedCollectionButton.favorite(
              selected: isSaved,
              label: isSaved
                  ? 'Remove from saved articles'
                  : 'Save to favorites',
              onPressed: archived
                  ? () => _removeArchivedCopy(snapshot)
                  : () => _requireAuthOrRun(
                      'Sign in to save articles to your favorites.',
                      () => blogAction(
                        context,
                        () => widget.controller.saveHeart(article.id),
                      ),
                    ),
            ),
            child: ListView(
              padding: EdgeInsets.only(
                bottom:
                    AppSpacing.margin +
                    MediaQuery.viewPaddingOf(context).bottom,
              ),
              children: [
                if (article.hasCoverSlot) ...[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: SpoonFeedImage(
                      image: article.coverImage,
                      placeholderIcon: Icons.local_cafe_outlined,
                      label: article.coverImageLabel ?? article.title,
                      aspectRatio: 16 / 10,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                ],
                _ArticleBody(body: article.body),
                if (isOwner) ...[
                  const SizedBox(height: AppSpacing.section),
                  _OwnerActionRow(
                    onEdit: () => _handleEdit(source),
                    onDelete: () => _handleDelete(source),
                  ),
                ] else if (isStaffMod) ...[
                  const SizedBox(height: AppSpacing.section),
                  SizedBox(
                    width: double.infinity,
                    child: MobileAction(
                      'Delete article',
                      () => _handleDelete(article),
                      style: MobileActionStyle.secondary,
                    ),
                  ),
                ],
                if (snapshot == null) ...[
                  const SizedBox(height: AppSpacing.section),
                  Text(
                    'Comments (${article.totalCommentCount})',
                    style: MobileType.section.style(),
                  ),
                  const SizedBox(height: AppSpacing.gap),
                  CommentComposer(
                    onSubmit: (body) async {
                      if (!widget.controller.isAuthenticated) {
                        _requireAuthOrRun(
                          'Sign in to post comments on articles.',
                          () {},
                        );
                        return false;
                      }
                      return blogAction(
                        context,
                        () => widget.controller.postText(article.id, body),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.section),
                  if (article.comments.isEmpty)
                    const SpoonFeedEmptyState(
                      heading: 'No comments yet',
                      description:
                          'Be the first to share your thoughts on this article.',
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.inset,
                      children: [
                        for (final comment in article.comments)
                          CommentItem(
                            key: ValueKey(comment.id),
                            comment: comment,
                            onToggleLike: (commentId) => _requireAuthOrRun(
                              'Sign in to like comments.',
                              () => blogAction(
                                context,
                                () => widget.controller.like(
                                  article.id,
                                  commentId,
                                ),
                              ),
                            ),
                            onPostReply: (parentId, body) async {
                              if (!widget.controller.isAuthenticated) {
                                _requireAuthOrRun(
                                  'Sign in to reply to comments.',
                                  () {},
                                );
                                return false;
                              }
                              return blogAction(
                                context,
                                () => widget.controller.postText(
                                  article.id,
                                  body,
                                  parentId,
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ArticleBody extends StatelessWidget {
  const _ArticleBody({required this.body});

  final String body;

  @override
  Widget build(BuildContext context) {
    final blocks = body
        .split(RegExp(r'\n\s*\n'))
        .map((block) => block.trim())
        .where((block) => block.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.inset,
      children: [
        for (final block in blocks)
          if (block.startsWith('## '))
            Text(block.substring(3).trim(), style: MobileType.section.style())
          else
            Text(block, style: MobileType.reading.style()),
      ],
    );
  }
}

/// Side-by-side Edit and outlined destructive Delete actions matching the Figma
/// author article detail screen, stacking cleanly on very narrow widths.
class _OwnerActionRow extends StatelessWidget {
  const _OwnerActionRow({required this.onEdit, required this.onDelete});

  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final editButton = MobileAction(
      'Edit article',
      onEdit,
      style: MobileActionStyle.secondary,
    );
    final deleteButton = OutlinedButton(
      onPressed: onDelete,
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.bgSurface,
        foregroundColor: AppColors.danger,
        side: const BorderSide(color: AppColors.danger),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        minimumSize: const Size(0, AppDimensions.touch),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.section,
          vertical: AppSpacing.micro,
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: MobileAction.labelStyle,
      ),
      child: const Text('Delete article', textAlign: TextAlign.center),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final minRequired = math.max(
          const MobileAction('Edit article', null).preferredWidth(context),
          const MobileAction('Delete article', null).preferredWidth(context),
        );
        if ((box.maxWidth - AppSpacing.gap) / 2 < minRequired) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.gap,
            children: [editButton, deleteButton],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.gap,
            children: [
              Expanded(child: editButton),
              Expanded(child: deleteButton),
            ],
          ),
        );
      },
    );
  }
}
