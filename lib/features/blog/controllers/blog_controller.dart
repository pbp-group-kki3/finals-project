import 'package:flutter/foundation.dart';
import '../data/blog_fixtures.dart';
import '../models/blog_article.dart';

/// In-memory state controller for the Blog frontend (Phases 2–4).
///
/// Manages local fixtures, search, topic filtering, saved article IDs,
/// CRUD actions, and inline comments/replies/likes without backend calls.
class BlogController extends ChangeNotifier {
  BlogController({
    List<BlogArticle>? initialArticles,
    Set<String>? initialSavedIds,
    bool isAuthenticated = true,
    String? currentUsername = BlogFixtures.demoAuthorName,
    bool isStaff = false,
  }) : _articles = List<BlogArticle>.from(
         initialArticles ?? BlogFixtures.initialArticles(),
       ),
       _savedArticleIds = Set<String>.from(initialSavedIds ?? const <String>{}),
       _isAuthenticated = isAuthenticated,
       _currentUsername = currentUsername,
       _isStaff = isStaff;

  final List<BlogArticle> _articles;
  final Set<String> _savedArticleIds;

  String _searchQuery = '';
  BlogTopic _selectedTopic = BlogTopic.all;
  bool _isAuthenticated;
  String? _currentUsername;
  bool _isStaff;
  bool _isLoading = false;
  String? _errorMessage;
  int _idSequence = 100;

  String get searchQuery => _searchQuery;
  BlogTopic get selectedTopic => _selectedTopic;
  bool get isAuthenticated => _isAuthenticated;
  String? get currentUsername => _currentUsername;
  bool get isStaff => _isStaff;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Whether a search query or non-All topic filter is currently active.
  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty || _selectedTopic != BlogTopic.all;

  List<BlogArticle> get allArticles => List.unmodifiable(_articles);

  /// Read-only list of articles currently saved by the local user.
  /// Exposed for future Profile module integration.
  List<BlogArticle> get savedArticles => _articles
      .where((article) => _savedArticleIds.contains(article.id))
      .toList(growable: false);

  Set<String> get savedArticleIds => Set.unmodifiable(_savedArticleIds);

  /// Articles authored by [currentUsername]. Returns empty for guests.
  List<BlogArticle> get authoredArticles {
    if (!_isAuthenticated || _currentUsername == null) return const [];
    final normalized = _currentUsername!.trim().toLowerCase();
    return _articles
        .where(
          (article) => article.authorName.trim().toLowerCase() == normalized,
        )
        .toList(growable: false);
  }

  /// Featured article shown in the unfiltered landing view.
  BlogArticle? get featuredArticle {
    if (_articles.isEmpty) return null;
    for (final article in _articles) {
      if (article.isFeatured) return article;
    }
    return _articles.first;
  }

  /// Articles displayed under the Latest section in the unfiltered landing view.
  List<BlogArticle> get latestArticles {
    final featured = featuredArticle;
    if (featured == null) return const [];
    final remaining = _articles
        .where((article) => article.id != featured.id)
        .toList(growable: false);
    return remaining.isNotEmpty ? remaining : _articles.toList(growable: false);
  }

  /// Filtered articles matching both [selectedTopic] and [searchQuery].
  List<BlogArticle> get filteredArticles {
    final query = _searchQuery.trim().toLowerCase();
    return _articles
        .where((article) {
          final matchesTopic =
              _selectedTopic == BlogTopic.all ||
              article.topic == _selectedTopic;
          if (!matchesTopic) return false;
          if (query.isEmpty) return true;
          return article.title.toLowerCase().contains(query) ||
              article.displaySummary.toLowerCase().contains(query) ||
              article.authorName.toLowerCase().contains(query) ||
              article.topic.label.toLowerCase().contains(query);
        })
        .toList(growable: false);
  }

  BlogArticle? findById(String id) {
    for (final article in _articles) {
      if (article.id == id) return article;
    }
    return null;
  }

  bool isSaved(String articleId) => _savedArticleIds.contains(articleId);

  bool isArticleOwner(BlogArticle article) {
    if (!_isAuthenticated || _currentUsername == null) return false;
    return article.authorName.trim().toLowerCase() ==
        _currentUsername!.trim().toLowerCase();
  }

  bool canEditArticle(BlogArticle article) => isArticleOwner(article);

  /// Staff can delete articles during moderation; owners can delete their own.
  bool canDeleteArticle(BlogArticle article) =>
      isArticleOwner(article) || (_isAuthenticated && _isStaff);

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void selectTopic(BlogTopic topic) {
    if (_selectedTopic == topic) return;
    _selectedTopic = topic;
    notifyListeners();
  }

  void clearFilters() {
    if (!hasActiveFilters) return;
    _searchQuery = '';
    _selectedTopic = BlogTopic.all;
    notifyListeners();
  }

  /// Updates simulated viewer identity for tests or isolated preview mode.
  void setViewerContext({
    required bool isAuthenticated,
    String? username,
    bool isStaff = false,
  }) {
    _isAuthenticated = isAuthenticated;
    _currentUsername = isAuthenticated ? username : null;
    _isStaff = isAuthenticated && isStaff;
    if (!isAuthenticated) {
      _savedArticleIds.clear();
    }
    notifyListeners();
  }

  /// Replaces local articles (useful for testing empty/populated states).
  void replaceArticles(List<BlogArticle> articles) {
    _articles
      ..clear()
      ..addAll(articles);
    _savedArticleIds.removeWhere(
      (id) => !_articles.any((article) => article.id == id),
    );
    notifyListeners();
  }

  /// Sets loading presentation state for frontend states and future async APIs.
  void setLoading(bool loading) {
    if (_isLoading == loading && (!loading || _errorMessage == null)) return;
    _isLoading = loading;
    if (loading) _errorMessage = null;
    notifyListeners();
  }

  /// Sets or clears an error presentation message.
  void setError(String? message) {
    final normalized = message?.trim().isEmpty == true ? null : message?.trim();
    if (_errorMessage == normalized && !_isLoading) return;
    _isLoading = false;
    _errorMessage = normalized;
    notifyListeners();
  }

  /// Clears any active error state (used by local retry actions).
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Toggles local saved state for [articleId]. Returns the new saved state.
  bool toggleSaved(String articleId) {
    if (!_isAuthenticated) return false;
    final added = _savedArticleIds.add(articleId);
    if (!added) {
      _savedArticleIds.remove(articleId);
    }
    notifyListeners();
    return added;
  }

  /// Creates and inserts a new local article at the top of the feed.
  BlogArticle createArticle({
    required String title,
    required BlogTopic topic,
    required String body,
    String summary = '',
    String? coverImageLabel,
  }) {
    final resolvedTopic = topic == BlogTopic.all ? BlogTopic.foodWaste : topic;
    final article = BlogArticle(
      id: 'local-article-${++_idSequence}',
      title: title.trim(),
      topic: resolvedTopic,
      authorName: _currentUsername ?? BlogFixtures.demoAuthorName,
      summary: summary.trim(),
      body: body.trim(),
      createdAt: DateTime.now(),
      coverImageLabel: coverImageLabel?.trim().isEmpty == true
          ? null
          : coverImageLabel?.trim(),
    );
    _articles.insert(0, article);
    notifyListeners();
    return article;
  }

  /// Updates an existing local article in place.
  BlogArticle? updateArticle({
    required String articleId,
    required String title,
    required BlogTopic topic,
    required String body,
    String summary = '',
    String? coverImageLabel,
  }) {
    final index = _articles.indexWhere((item) => item.id == articleId);
    if (index == -1) return null;
    final resolvedTopic = topic == BlogTopic.all ? BlogTopic.foodWaste : topic;
    final trimmedCover = coverImageLabel?.trim();
    final updated = _articles[index].copyWith(
      title: title.trim(),
      topic: resolvedTopic,
      summary: summary.trim(),
      body: body.trim(),
      coverImageLabel: trimmedCover == null || trimmedCover.isEmpty
          ? null
          : trimmedCover,
      clearCoverImageLabel: trimmedCover == null || trimmedCover.isEmpty,
    );
    _articles[index] = updated;
    notifyListeners();
    return updated;
  }

  /// Deletes [articleId] from the local in-memory list.
  bool deleteArticle(String articleId) {
    final before = _articles.length;
    _articles.removeWhere((article) => article.id == articleId);
    _savedArticleIds.remove(articleId);
    final removed = _articles.length != before;
    if (removed) notifyListeners();
    return removed;
  }

  /// Posts a top-level comment if [body] is non-empty after trimming.
  bool addComment(String articleId, String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty || !_isAuthenticated) return false;
    final index = _articles.indexWhere((article) => article.id == articleId);
    if (index == -1) return false;

    final comment = BlogComment(
      id: 'local-comment-${++_idSequence}',
      authorName: _currentUsername ?? BlogFixtures.demoAuthorName,
      body: trimmed,
      createdAt: DateTime.now(),
    );
    final current = _articles[index];
    _articles[index] = current.copyWith(
      comments: [comment, ...current.comments],
    );
    notifyListeners();
    return true;
  }

  /// Posts an inline reply beneath [parentCommentId] if [body] is non-empty.
  bool addReply(String articleId, String parentCommentId, String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty || !_isAuthenticated) return false;
    final index = _articles.indexWhere((article) => article.id == articleId);
    if (index == -1) return false;

    final reply = BlogComment(
      id: 'local-reply-${++_idSequence}',
      authorName: _currentUsername ?? BlogFixtures.demoAuthorName,
      body: trimmed,
      createdAt: DateTime.now(),
    );
    var added = false;
    final updatedComments = _articles[index].comments
        .map((comment) {
          if (comment.id != parentCommentId) return comment;
          added = true;
          return comment.copyWith(replies: [...comment.replies, reply]);
        })
        .toList(growable: false);
    if (!added) return false;

    _articles[index] = _articles[index].copyWith(comments: updatedComments);
    notifyListeners();
    return true;
  }

  /// Toggles like state for a top-level comment or nested reply independently
  /// from article save state.
  bool toggleCommentLike(String articleId, String commentId) {
    if (!_isAuthenticated) return false;
    final index = _articles.indexWhere((article) => article.id == articleId);
    if (index == -1) return false;

    var changed = false;
    BlogComment toggleSingle(BlogComment target) {
      changed = true;
      final nextLiked = !target.isLiked;
      final nextCount = nextLiked
          ? target.likeCount + 1
          : (target.likeCount > 0 ? target.likeCount - 1 : 0);
      return target.copyWith(isLiked: nextLiked, likeCount: nextCount);
    }

    final updatedComments = _articles[index].comments
        .map((comment) {
          if (comment.id == commentId) {
            return toggleSingle(comment);
          }
          if (comment.replies.any((reply) => reply.id == commentId)) {
            final updatedReplies = comment.replies
                .map((reply) {
                  return reply.id == commentId ? toggleSingle(reply) : reply;
                })
                .toList(growable: false);
            return comment.copyWith(replies: updatedReplies);
          }
          return comment;
        })
        .toList(growable: false);

    if (!changed) return false;
    _articles[index] = _articles[index].copyWith(comments: updatedComments);
    notifyListeners();
    return true;
  }
}
