import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../data/blog_api.dart';
import '../models/blog_article.dart';

enum ArticleDeleteResult { deleted, bookmarkCleanupFailed }

/// Blog state for the Django-backed feed and explicitly injected previews.
class BlogController extends ChangeNotifier {
  BlogController({
    List<BlogArticle>? initialArticles,
    Set<String>? initialSavedIds,
    bool isAuthenticated = false,
    String? currentUsername,
    bool isStaff = false,
  }) : _articles = List<BlogArticle>.from(
         initialArticles ?? const <BlogArticle>[],
       ),
       _savedArticleIds = Set<String>.from(initialSavedIds ?? const <String>{}),
       _isAuthenticated = isAuthenticated,
       _currentUsername = currentUsername,
       _isStaff = isStaff;

  BlogController.online(BlogApi api)
    : _articles = [],
      _savedArticleIds = {},
      _isAuthenticated = false,
      _currentUsername = null,
      _isStaff = false {
    _api = api;
    _monitor = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (_sessionStamp != _stamp) reload();
    });
    reload();
  }
  BlogApi? _api;
  bool get online => _api != null;
  Timer? _monitor;
  Object? _sessionStamp;
  Object? get _stamp {
    final s = _api!.session;
    return (s.loggedIn, s.jsonData, s.cookies['sessionid']?.value);
  }

  int _generation = 0;
  int get sessionVersion => _generation;
  void requireVersion(int version) {
    if (online) _check(version);
  }

  bool _busy = false;
  int? _viewerId;
  List<BlogArticle> _mine = [];
  final Map<String, BlogArticle> _details = {};
  final Map<String, (bool, bool)> _permissions = {};

  Future<void> reload() async {
    if (!online) {
      clearError();
      return;
    }
    final version = ++_generation;
    _sessionStamp = _stamp;
    _busy = false;
    _articles.clear();
    _mine = [];
    _details.clear();
    _permissions.clear();
    _savedArticleIds.clear();
    _viewerId = null;
    _isAuthenticated = false;
    _currentUsername = null;
    _isStaff = false;
    setLoading(true);
    try {
      final session = await _api!.viewer();
      if (version != _generation) return;
      final user = session['viewer'] as Json?;
      final feed = (await _api!.send('GET', 'articles/'))['articles'] as List;
      final mine = user == null
          ? []
          : (await _api!.send('GET', 'articles/?mine=true'))['articles']
                as List;
      if (version != _generation || _sessionStamp != _stamp) return;
      final articles = feed.cast<Json>().map((j) => readArticle(j)).toList();
      _mine = mine.cast<Json>().map((j) => readArticle(j)).toList();
      _viewerId = user?['id'] as int?;
      _currentUsername = user?['username'] as String?;
      _isAuthenticated = user != null;
      _isStaff = user?['is_staff'] == true;
      _articles.addAll(articles);
      for (final j in [...feed, ...mine]) {
        if (j['is_saved'] == true) _savedArticleIds.add(j['slug'] as String);
      }
      setLoading(false);
    } catch (e) {
      if (version == _generation) setError(e.toString());
    }
  }

  Future<T> _run<T>(Future<T> Function(int) operation) async {
    if (_busy) throw StateError('Please wait for the current Blog action.');
    _busy = true;
    final version = _generation;
    try {
      return await operation(version);
    } finally {
      if (version == _generation) _busy = false;
    }
  }

  void _check(int version) {
    if (version != _generation || _sessionStamp != _stamp) {
      throw StateError('Account changed. Reopen Blog.');
    }
  }

  Future<String> _token(int version) async {
    final state = await _api!.viewer();
    _check(version);
    if (_viewerId == null || state['viewer']?['id'] != _viewerId) {
      unawaited(reload());
      throw StateError('Your login changed. Sign in and reopen Blog.');
    }
    return state['csrf'] as String;
  }

  BlogArticle _store(Json j) {
    final a = readArticle(j, detail: true);
    _details[a.id] = a;
    _permissions[a.id] = (j['can_edit'] as bool, j['can_delete'] as bool);
    if (j['is_saved'] == true) {
      _savedArticleIds.add(a.id);
    } else {
      _savedArticleIds.remove(a.id);
    }
    void put(List<BlogArticle> items) {
      final i = items.indexWhere((x) => x.id == a.id);
      if (i < 0) {
        items.insert(0, a);
      } else {
        items[i] = a;
      }
    }

    if (j['is_published'] == true) put(_articles);
    if (j['can_edit'] == true) put(_mine);
    notifyListeners();
    return a;
  }

  Future<void> open(String slug) async {
    if (!online) return;
    await _run((v) async {
      final r = await _api!.send('GET', 'articles/$slug/');
      _check(v);
      _store(r['article'] as Json);
    });
  }

  Future<SavedBlogArticle> openSavedArticle(int id) => _run((version) async {
    final snapshot = await _api!.savedArticle(id);
    _check(version);
    final slug = snapshot.sourceSlug;
    if (slug != null) {
      final response = await _api!.send('GET', 'articles/$slug/');
      _check(version);
      _store(response['article'] as Json);
    }
    return snapshot;
  });

  Future<void> removeArchivedBookmark(int id) => _run((version) async {
    await _api!.send('DELETE', 'saved/$id/', csrf: await _token(version));
    _check(version);
  });

  Future<BlogArticle> publish(
    String? slug,
    String title,
    BlogTopic topic,
    String summary,
    String body,
    XFile? cover,
    String? label,
  ) async {
    if (!online) {
      return slug == null
          ? createArticle(
              title: title,
              topic: topic,
              body: body,
              summary: summary,
              coverImageLabel: label,
            )
          : updateArticle(
              articleId: slug,
              title: title,
              topic: topic,
              body: body,
              summary: summary,
              coverImageLabel: label,
            )!;
    }
    return _run((v) async {
      final csrf = await _token(v);
      final r = await _api!.send(
        slug == null ? 'POST' : 'PATCH',
        slug == null ? 'articles/' : 'articles/$slug/',
        fields: {
          'title': title,
          'topic': topicKeys[topic]!,
          'summary': summary,
          'body': body,
        },
        cover: cover,
        csrf: csrf,
      );
      _check(v);
      return _store(r['article'] as Json);
    });
  }

  Future<ArticleDeleteResult> remove(String slug) async {
    if (!online) {
      deleteArticle(slug);
      return ArticleDeleteResult.deleted;
    }
    return _run((v) async {
      final csrf = await _token(v);
      int? bookmarkId;
      if (_permissions[slug]?.$1 == true) {
        // After source deletion Django clears article_slug on preserved snapshots.
        // Resolve this author's current bookmark, including one re-saved in another tab.
        final saved = await _api!.saved();
        _check(v);
        for (final record in saved) {
          if (record['article_slug'] == slug) {
            bookmarkId = record['id'] as int;
            break;
          }
        }
      }
      await _api!.send('DELETE', 'articles/$slug/', csrf: csrf);
      _check(v);
      _details.remove(slug);
      _permissions.remove(slug);
      _mine.removeWhere((a) => a.id == slug);
      deleteArticle(slug);
      if (bookmarkId != null) {
        try {
          await _api!.send('DELETE', 'saved/$bookmarkId/', csrf: csrf);
        } catch (error) {
          _check(v);
          if (error is! BlogHttpException || error.statusCode != 404) {
            return ArticleDeleteResult.bookmarkCleanupFailed;
          }
        }
        _check(v);
      }
      return ArticleDeleteResult.deleted;
    });
  }

  Future<void> saveHeart(String slug) async {
    if (!online) {
      toggleSaved(slug);
      return;
    }
    await _run((v) async {
      final r = await _api!.send(
        'POST',
        'articles/$slug/save/',
        fields: {'saved': (!isSaved(slug)).toString()},
        csrf: await _token(v),
      );
      _check(v);
      if (r['is_saved'] as bool) {
        _savedArticleIds.add(slug);
      } else {
        _savedArticleIds.remove(slug);
      }
      notifyListeners();
    });
  }

  Future<void> postText(String slug, String text, [String? parent]) async {
    if (!online) {
      if (parent == null) {
        addComment(slug, text);
      } else {
        addReply(slug, parent, text);
      }
      return;
    }
    await _run((v) async {
      final r = await _api!.send(
        'POST',
        'articles/$slug/comments/',
        fields: {'text': text, 'parent_id': ?parent},
        csrf: await _token(v),
      );
      _check(v);
      final a = _details[slug]!;
      final c = readComment(r['comment'] as Json);
      _updateDiscussion(
        a,
        parent == null
            ? [c, ...a.comments]
            : [
                for (final p in a.comments)
                  p.id == parent ? p.copyWith(replies: [...p.replies, c]) : p,
              ],
        r['comment_count'] as int,
      );
    });
  }

  Future<void> like(String slug, String id) async {
    if (!online) {
      toggleCommentLike(slug, id);
      return;
    }
    await _run((v) async {
      final a = _details[slug]!;
      final c = a.comments
          .expand((p) => [p, ...p.replies])
          .firstWhere((p) => p.id == id);
      final r = await _api!.send(
        'POST',
        'articles/$slug/comments/$id/like/',
        fields: {'liked': (!c.isLiked).toString()},
        csrf: await _token(v),
      );
      _check(v);
      BlogComment apply(BlogComment p) => p.id == id
          ? p.copyWith(
              isLiked: r['is_liked'] as bool,
              likeCount: r['like_count'] as int,
            )
          : p.copyWith(replies: p.replies.map(apply).toList());
      _updateDiscussion(a, a.comments.map(apply).toList(), a.totalCommentCount);
    });
  }

  void _updateDiscussion(BlogArticle a, List<BlogComment> comments, int count) {
    final next = a.copyWith(comments: comments, serverCount: count);
    _details[a.id] = next;
    for (final items in [_articles, _mine]) {
      final i = items.indexWhere((p) => p.id == a.id);
      if (i >= 0) items[i] = next;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _generation++;
    _monitor?.cancel();
    _api?.close();
    super.dispose();
  }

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
    if (online) return List.unmodifiable(_mine);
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
    return online || remaining.isNotEmpty
        ? remaining
        : _articles.toList(growable: false);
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
    if (online && _details.containsKey(id)) return _details[id];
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

  bool canEditArticle(BlogArticle article) =>
      online ? _permissions[article.id]?.$1 == true : isArticleOwner(article);

  /// Staff can delete articles during moderation; owners can delete their own.
  bool canDeleteArticle(BlogArticle article) => online
      ? _permissions[article.id]?.$2 == true
      : isArticleOwner(article) || (_isAuthenticated && _isStaff);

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

  String get _localAuthor {
    final name = _currentUsername;
    if (!_isAuthenticated || name == null || name.trim().isEmpty) {
      throw StateError('Sign in to write.');
    }
    return name;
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
      authorName: _localAuthor,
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
      authorName: _localAuthor,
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
      authorName: _localAuthor,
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
