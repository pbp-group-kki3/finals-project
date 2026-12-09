import 'package:flutter_test/flutter_test.dart';
import 'package:spoonfed_mobile/features/blog/controllers/blog_controller.dart';
import 'package:spoonfed_mobile/features/blog/data/blog_fixtures.dart';
import 'package:spoonfed_mobile/features/blog/models/blog_article.dart';

void main() {
  group('BlogController local state', () {
    test('filters by search query across title, summary, and author', () {
      final controller = BlogController();

      controller.setSearchQuery('cauliflower');
      expect(
        controller.filteredArticles.map((a) => a.id),
        contains('mock-cauliflower'),
      );

      controller.setSearchQuery('Nadia');
      expect(controller.filteredArticles.map((a) => a.id), [
        'mock-packaging-swap',
      ]);

      controller.setSearchQuery('no-such-article');
      expect(controller.filteredArticles, isEmpty);

      controller.clearFilters();
      expect(controller.hasActiveFilters, isFalse);
      expect(controller.filteredArticles.length, 5);
    });

    test('filters by topic and supports empty topic state', () {
      final controller = BlogController();

      controller.selectTopic(BlogTopic.nutritionLabels);
      expect(controller.filteredArticles.map((a) => a.id), [
        'mock-nutrition-labels',
      ]);

      controller.selectTopic(BlogTopic.recycling);
      expect(controller.filteredArticles, isEmpty);

      controller.selectTopic(BlogTopic.all);
      expect(controller.filteredArticles.length, 5);
    });

    test('toggles saved article state only when authenticated', () {
      final controller = BlogController(isAuthenticated: true);

      expect(controller.isSaved('mock-cauliflower'), isFalse);
      expect(controller.toggleSaved('mock-cauliflower'), isTrue);
      expect(controller.isSaved('mock-cauliflower'), isTrue);
      expect(controller.savedArticles.map((a) => a.id), ['mock-cauliflower']);

      expect(controller.toggleSaved('mock-cauliflower'), isFalse);
      expect(controller.savedArticles, isEmpty);

      controller.setViewerContext(isAuthenticated: false);
      expect(controller.toggleSaved('mock-cauliflower'), isFalse);
      expect(controller.savedArticles, isEmpty);
    });

    test('supports creating, editing, and deleting local articles', () {
      final controller = BlogController(
        isAuthenticated: true,
        currentUsername: 'Qeela',
      );

      final created = controller.createArticle(
        title: 'Zero-waste herb storage',
        topic: BlogTopic.foodWaste,
        summary: 'Keep cilantro and basil crisp for two weeks.',
        body: 'Wrap washed stems in a damp cloth inside an airtight jar.',
        coverImageLabel: 'Zero-waste kitchen prep',
      );

      expect(controller.findById(created.id), isNotNull);
      expect(controller.authoredArticles.map((a) => a.id), [created.id]);

      final updated = controller.updateArticle(
        articleId: created.id,
        title: 'Updated herb storage',
        topic: BlogTopic.seasonalFood,
        summary: 'Keep herbs fresh longer.',
        body: 'Store upright in a small jar of water.',
      );
      expect(updated?.title, 'Updated herb storage');
      expect(updated?.topic, BlogTopic.seasonalFood);
      expect(updated?.coverImageLabel, isNull);

      controller.toggleSaved(created.id);
      expect(controller.isSaved(created.id), isTrue);

      expect(controller.deleteArticle(created.id), isTrue);
      expect(controller.findById(created.id), isNull);
      expect(controller.isSaved(created.id), isFalse);
    });

    test('handles empty-state transitions cleanly', () {
      final controller = BlogController();
      expect(controller.allArticles, isNotEmpty);

      controller.replaceArticles(const []);
      expect(controller.allArticles, isEmpty);
      expect(controller.featuredArticle, isNull);
      expect(controller.latestArticles, isEmpty);
      expect(controller.authoredArticles, isEmpty);
    });

    test('validates comment and reply inputs and isolates comment likes', () {
      final controller = BlogController(
        initialArticles: BlogFixtures.initialArticles(),
        isAuthenticated: true,
        currentUsername: 'Qeela',
      );

      expect(controller.addComment('mock-cauliflower', '   '), isFalse);
      expect(
        controller.addComment('mock-cauliflower', 'Helpful kitchen tip!'),
        isTrue,
      );

      final updated = controller.findById('mock-cauliflower')!;
      expect(updated.comments.first.body, 'Helpful kitchen tip!');
      final newCommentId = updated.comments.first.id;

      expect(
        controller.addReply('mock-cauliflower', newCommentId, '   \n '),
        isFalse,
      );
      expect(
        controller.addReply('mock-cauliflower', newCommentId, 'Thanks!'),
        isTrue,
      );

      final withReply = controller.findById('mock-cauliflower')!;
      expect(withReply.comments.first.replies.single.body, 'Thanks!');

      // Comment likes remain independent from article saved state.
      expect(controller.isSaved('mock-cauliflower'), isFalse);
      expect(
        controller.toggleCommentLike('mock-cauliflower', newCommentId),
        isTrue,
      );
      final liked = controller.findById('mock-cauliflower')!;
      expect(liked.comments.first.isLiked, isTrue);
      expect(liked.comments.first.likeCount, 1);
      expect(controller.isSaved('mock-cauliflower'), isFalse);
    });

    test('manages loading and error states distinctly from empty states', () {
      final controller = BlogController();

      controller.setLoading(true);
      expect(controller.isLoading, isTrue);
      expect(controller.errorMessage, isNull);

      controller.setError('Failed to load articles.');
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, 'Failed to load articles.');

      controller.clearError();
      expect(controller.errorMessage, isNull);
    });
  });
}
