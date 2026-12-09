import 'package:flutter/material.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../../../core/widgets/mobile_search.dart';
import '../controllers/blog_controller.dart';
import '../models/blog_article.dart';
import '../widgets/article_row.dart';
import '../widgets/blog_topic_filters.dart';
import '../widgets/delete_article_dialog.dart';
import '../widgets/featured_article_card.dart';
import 'article_detail_page.dart';
import 'article_form_page.dart';
import 'create_article_page.dart';

/// Primary Blog landing screen mounted inside [AppShell].
class BlogPage extends StatefulWidget {
  const BlogPage({
    super.key,
    this.controller,
    this.onRequireAuth,
    this.onRetry,
    this.isAuthenticated,
    this.currentUsername,
    this.isStaff,
  });

  /// Optional caller-owned controller (used for tests, previews, or Profile sync).
  final BlogController? controller;

  /// Callback invoked when a guest user triggers an authenticated action.
  final VoidCallback? onRequireAuth;

  /// Optional retry callback when [BlogController.errorMessage] is active.
  final VoidCallback? onRetry;

  /// Optional viewer overrides when [BlogPage] manages its own controller.
  final bool? isAuthenticated;
  final String? currentUsername;
  final bool? isStaff;

  @override
  State<BlogPage> createState() => _BlogPageState();
}

class _BlogPageState extends State<BlogPage> {
  late BlogController _controller;
  late bool _ownsController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        BlogController(
          isAuthenticated: widget.isAuthenticated ?? true,
          currentUsername: widget.currentUsername ?? 'Sasa',
          isStaff: widget.isStaff ?? false,
        );
    _searchController.text = _controller.searchQuery;
  }

  @override
  void didUpdateWidget(covariant BlogPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (_ownsController) {
        _controller.dispose();
      }
      _ownsController = widget.controller == null;
      _controller =
          widget.controller ??
          BlogController(
            isAuthenticated: widget.isAuthenticated ?? true,
            currentUsername: widget.currentUsername ?? 'Sasa',
            isStaff: widget.isStaff ?? false,
          );
      _searchController.text = _controller.searchQuery;
    } else if (_ownsController &&
        (widget.isAuthenticated != oldWidget.isAuthenticated ||
            widget.currentUsername != oldWidget.currentUsername ||
            widget.isStaff != oldWidget.isStaff)) {
      _controller.setViewerContext(
        isAuthenticated: widget.isAuthenticated ?? true,
        username: widget.currentUsername ?? 'Sasa',
        isStaff: widget.isStaff ?? false,
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _requireAuthOrRun(String description, VoidCallback action) {
    if (_controller.isAuthenticated) {
      action();
      return;
    }
    if (widget.onRequireAuth != null) {
      widget.onRequireAuth!();
      return;
    }
    showBlogAuthRequiredDialog(context, description: description);
  }

  Future<void> _handleWriteArticle() async {
    _requireAuthOrRun('Sign in to write and publish a new article.', () async {
      final draft = await Navigator.of(context).push<BlogArticleDraft>(
        MaterialPageRoute(builder: (_) => const CreateArticlePage()),
      );
      if (draft == null || !mounted) return;
      final created = _controller.createArticle(
        title: draft.title,
        topic: draft.topic,
        summary: draft.summary,
        body: draft.body,
        coverImageLabel: draft.coverImageLabel,
      );
      await _openArticle(created);
    });
  }

  Future<void> _openArticle(BlogArticle article) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ArticleDetailPage(
          articleId: article.id,
          controller: _controller,
          onRequireAuth: widget.onRequireAuth,
        ),
      ),
    );
  }

  void _handleToggleSave(BlogArticle article) {
    _requireAuthOrRun(
      'Sign in to save articles to your favorites.',
      () => _controller.toggleSaved(article.id),
    );
  }

  void _clearSearchAndFilters() {
    _searchController.clear();
    _controller.clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.mobile,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (_searchController.text != _controller.searchQuery) {
            _searchController.value = TextEditingValue(
              text: _controller.searchQuery,
              selection: TextSelection.collapsed(
                offset: _controller.searchQuery.length,
              ),
            );
          }

          return LayoutBuilder(
            builder: (context, box) {
              final gutter = AppBreakpoint.fromWidth(box.maxWidth).gutter;
              final bottomInset =
                  AppSpacing.margin + MediaQuery.paddingOf(context).bottom;
              final allArticles = _controller.allArticles;
              final hasFilters = _controller.hasActiveFilters;
              final filtered = _controller.filteredArticles;

              return ListView(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  AppSpacing.section,
                  gutter,
                  bottomInset,
                ),
                children: [
                  _BlogHeaderRow(onWriteArticle: _handleWriteArticle),
                  const SizedBox(height: AppSpacing.gap),
                  Text(
                    'Short reads on food waste, packaging, carbon footprints and reading nutrition labels.',
                    style: MobileType.body.style(AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  SpoonFeedSearchField(
                    controller: _searchController,
                    hint: 'Search articles',
                    label: 'Search articles',
                    onChanged: _controller.setSearchQuery,
                    onSubmitted: _controller.setSearchQuery,
                    onClear: () => _controller.setSearchQuery(''),
                  ),
                  const SizedBox(height: AppSpacing.inset),
                  BlogTopicFilters(
                    selectedTopic: _controller.selectedTopic,
                    onTopicSelected: _controller.selectTopic,
                  ),
                  const SizedBox(height: AppSpacing.section),
                  if (_controller.isLoading)
                    const _BlogLoadingCard()
                  else if (_controller.errorMessage != null)
                    SpoonFeedEmptyState(
                      icon: Icons.error_outline,
                      heading: 'Unable to load articles',
                      description: _controller.errorMessage!,
                      primary: MobileAction(
                        'Try again',
                        widget.onRetry ?? _controller.clearError,
                      ),
                    )
                  else if (allArticles.isEmpty)
                    const SpoonFeedEmptyState(
                      heading: 'No published articles yet',
                      description:
                          'Published articles will appear here. You can sign in to write the first one.',
                    )
                  else if (hasFilters)
                    _FilteredArticlesSection(
                      selectedTopic: _controller.selectedTopic,
                      searchQuery: _controller.searchQuery,
                      articles: filtered,
                      isSaved: _controller.isSaved,
                      onRead: _openArticle,
                      onToggleSave: _handleToggleSave,
                      onClearFilters: _clearSearchAndFilters,
                    )
                  else
                    _DefaultFeedSections(
                      controller: _controller,
                      onRead: _openArticle,
                      onToggleSave: _handleToggleSave,
                      onWriteArticle: _handleWriteArticle,
                    ),
                  const SizedBox(height: AppSpacing.margin),
                  const Divider(),
                  const SizedBox(height: AppSpacing.inset),
                  Text(
                    '© 2026 PBP Kelompok 3 KKI. Fakultas Ilmu Komputer, Universitas Indonesia.',
                    style: MobileType.secondary.style(AppColors.textSecondary),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _BlogHeaderRow extends StatelessWidget {
  const _BlogHeaderRow({required this.onWriteArticle});

  final VoidCallback onWriteArticle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.gap,
      runSpacing: AppSpacing.gap,
      children: [
        Text('Blog', style: MobileType.page.style()),
        FilledButton.icon(
          onPressed: onWriteArticle,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Write article'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.brand,
            foregroundColor: AppColors.textOnBrand,
            minimumSize: const Size(0, AppDimensions.touch),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.inset,
              vertical: AppSpacing.gap,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: MobileType.control.style(),
          ),
        ),
      ],
    );
  }
}

class _FilteredArticlesSection extends StatelessWidget {
  const _FilteredArticlesSection({
    required this.selectedTopic,
    required this.searchQuery,
    required this.articles,
    required this.isSaved,
    required this.onRead,
    required this.onToggleSave,
    required this.onClearFilters,
  });

  final BlogTopic selectedTopic;
  final String searchQuery;
  final List<BlogArticle> articles;
  final bool Function(String id) isSaved;
  final ValueChanged<BlogArticle> onRead;
  final ValueChanged<BlogArticle> onToggleSave;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final trimmedQuery = searchQuery.trim();
    if (articles.isEmpty) {
      final heading = trimmedQuery.isNotEmpty
          ? 'No matching articles'
          : 'No articles in ${selectedTopic.label}';
      final description = trimmedQuery.isNotEmpty
          ? 'No articles matched "$trimmedQuery". Try another keyword or clear your filters.'
          : 'There are no published articles under ${selectedTopic.label} yet.';
      return SpoonFeedEmptyState(
        heading: heading,
        description: description,
        primary: MobileAction('Clear filters', onClearFilters),
      );
    }

    final heading = selectedTopic == BlogTopic.all
        ? 'Search results (${articles.length})'
        : '${selectedTopic.label} (${articles.length})';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.inset,
      children: [
        Text(heading, style: MobileType.section.style()),
        _ArticleRowCollection(
          articles: articles,
          isSaved: isSaved,
          onRead: onRead,
          onToggleSave: onToggleSave,
        ),
      ],
    );
  }
}

class _DefaultFeedSections extends StatelessWidget {
  const _DefaultFeedSections({
    required this.controller,
    required this.onRead,
    required this.onToggleSave,
    required this.onWriteArticle,
  });

  final BlogController controller;
  final ValueChanged<BlogArticle> onRead;
  final ValueChanged<BlogArticle> onToggleSave;
  final VoidCallback onWriteArticle;

  @override
  Widget build(BuildContext context) {
    final featured = controller.featuredArticle;
    final authored = controller.authoredArticles;
    final latest = controller.latestArticles;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (featured != null) ...[
          Text('Featured', style: MobileType.section.style()),
          const SizedBox(height: AppSpacing.gap),
          FeaturedArticleCard(
            article: featured,
            isSaved: controller.isSaved(featured.id),
            onRead: () => onRead(featured),
            onToggleSave: () => onToggleSave(featured),
          ),
        ],
        if (controller.isAuthenticated) ...[
          const SizedBox(height: AppSpacing.section),
          Text('Your articles', style: MobileType.section.style()),
          const SizedBox(height: AppSpacing.gap),
          if (authored.isEmpty)
            SpoonFeedEmptyState(
              heading: 'No authored articles yet',
              description: 'Articles you write and publish will appear here.',
              primary: MobileAction('Write article', onWriteArticle),
            )
          else
            _ArticleRowCollection(
              articles: authored,
              isSaved: controller.isSaved,
              onRead: onRead,
              onToggleSave: onToggleSave,
            ),
        ],
        if (latest.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          Text('Latest', style: MobileType.section.style()),
          const SizedBox(height: AppSpacing.gap),
          _ArticleRowCollection(
            articles: latest,
            isSaved: controller.isSaved,
            onRead: onRead,
            onToggleSave: onToggleSave,
          ),
        ],
      ],
    );
  }
}

class _BlogLoadingCard extends StatelessWidget {
  const _BlogLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: AppSpacing.margin,
        ),
        child: Row(
          spacing: AppSpacing.inset,
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.brand,
              ),
            ),
            Expanded(
              child: Text(
                'Loading articles...',
                style: MobileType.body.style(AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArticleRowCollection extends StatelessWidget {
  const _ArticleRowCollection({
    required this.articles,
    required this.isSaved,
    required this.onRead,
    required this.onToggleSave,
  });

  final List<BlogArticle> articles;
  final bool Function(String id) isSaved;
  final ValueChanged<BlogArticle> onRead;
  final ValueChanged<BlogArticle> onToggleSave;

  @override
  Widget build(BuildContext context) {
    return ResponsiveGrid(
      minItemWidth: 340,
      spacing: AppSpacing.inset,
      children: [
        for (final article in articles)
          ArticleRow(
            article: article,
            isSaved: isSaved(article.id),
            onRead: () => onRead(article),
            onToggleSave: () => onToggleSave(article),
          ),
      ],
    );
  }
}
