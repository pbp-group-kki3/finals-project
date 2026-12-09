import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonfed_mobile/core/theme/app_theme.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_actions.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_navigation.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_layouts.dart';
import 'blog_fixtures.dart';
import 'package:spoonfed_mobile/features/blog/models/blog_article.dart';
import 'package:spoonfed_mobile/features/blog/screens/article_detail_page.dart';
import 'package:spoonfed_mobile/features/blog/screens/blog_page.dart';
import 'package:spoonfed_mobile/features/blog/screens/create_article_page.dart';
import 'package:spoonfed_mobile/features/blog/screens/edit_article_page.dart';
import 'package:spoonfed_mobile/features/blog/widgets/saved_articles_list.dart';
import 'package:spoonfed_mobile/features/blog/widgets/featured_article_card.dart';

Widget _wrapWithShell(Widget child) {
  return MaterialApp(
    theme: AppTheme.base,
    home: SpoonFeedPrimaryLayout(
      selected: PrimaryDestination.blog,
      onSelected: (_) {},
      child: child,
    ),
  );
}

void main() {
  testWidgets(
    'a missing cover shows the coffee icon and keeps Read article usable',
    (t) async {
      final article = BlogFixtures.initialArticles().first.copyWith(
        coverImage: const AssetImage('missing-blog-cover.png'),
      );
      var opened = false;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FeaturedArticleCard(
              article: article,
              isSaved: false,
              onRead: () => opened = true,
              onToggleSave: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byIcon(Icons.local_cafe_outlined), findsOneWidget);
      await t.tap(find.text('Read article'));
      expect(opened, isTrue);
    },
  );

  testWidgets('Blog landing displays authenticated sections and all 8 topics', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);

    final controller = fixtureController(
      isAuthenticated: true,
      currentUsername: 'Sasa',
    );
    addTearDown(controller.dispose);

    await t.pumpWidget(_wrapWithShell(BlogPage(controller: controller)));
    await t.pumpAndSettle();

    expect(find.text('Blog'), findsWidgets);
    expect(find.text('Write article'), findsOneWidget);
    expect(find.text('Featured'), findsOneWidget);
    expect(find.text('Your articles'), findsOneWidget);
    expect(find.text('Latest'), findsOneWidget);

    for (final topic in BlogTopic.values) {
      expect(find.text(topic.label), findsOneWidget);
    }

    // No decorative avatars on landing article cards.
    expect(find.byType(CircleAvatar), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'Guest landing hides personal Your articles and invokes callback',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);

      var authPrompted = 0;
      final controller = fixtureController(isAuthenticated: false);
      addTearDown(controller.dispose);

      await t.pumpWidget(
        _wrapWithShell(
          BlogPage(controller: controller, onRequireAuth: () => authPrompted++),
        ),
      );
      await t.pumpAndSettle();

      expect(find.text('Featured'), findsOneWidget);
      expect(find.text('Your articles'), findsNothing);
      expect(find.text('Latest'), findsOneWidget);
      expect(find.text('Write article'), findsOneWidget);

      await t.tap(find.text('Write article'));
      await t.pumpAndSettle();
      expect(authPrompted, 1);
    },
  );

  testWidgets('Empty Blog state renders No published articles yet', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);

    final controller = fixtureController(
      initialArticles: const [],
      isAuthenticated: false,
    );
    addTearDown(controller.dispose);

    await t.pumpWidget(_wrapWithShell(BlogPage(controller: controller)));
    await t.pumpAndSettle();

    expect(find.text('No published articles yet'), findsOneWidget);
    expect(
      find.text(
        'Published articles will appear here. You can sign in to write the first one.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Search and topic filtering update feed and empty filter state', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);

    final controller = fixtureController();
    addTearDown(controller.dispose);

    await t.pumpWidget(_wrapWithShell(BlogPage(controller: controller)));
    await t.pumpAndSettle();

    await t.enterText(find.byType(TextField), 'Reading food');
    await t.pumpAndSettle();
    expect(find.text('Reading food labels'), findsOneWidget);
    expect(find.text('Make the most of cauliflower'), findsNothing);

    await t.enterText(find.byType(TextField), 'unknown-query-xyz');
    await t.pumpAndSettle();
    expect(find.text('No matching articles'), findsOneWidget);

    expect(find.text('Clear filters'), findsNothing);

    await t.enterText(find.byType(TextField), '');
    await t.pumpAndSettle();
    expect(find.text('Featured'), findsOneWidget);

    controller.selectTopic(BlogTopic.sustainableShopping);
    await t.pumpAndSettle();
    expect(find.text('No articles in Sustainable shopping'), findsOneWidget);
    expect(find.text('Clear filters'), findsNothing);
  });

  testWidgets(
    'Article detail shows heart beside title, owner actions, comments and replies',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);

      final controller = fixtureController(
        isAuthenticated: true,
        currentUsername: 'Sasa',
      );
      addTearDown(controller.dispose);

      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.base,
          home: ArticleDetailPage(
            articleId: 'mock-cauliflower',
            controller: controller,
          ),
        ),
      );
      await t.pumpAndSettle();

      // Heart aligned with page title, below Back.
      final backDy = t.getCenter(find.text('Back')).dy;
      final titleDy = t.getCenter(find.text('Make the most of cauliflower')).dy;
      final heartDy = t.getCenter(find.byTooltip('Save to favorites')).dy;
      expect(backDy, lessThan(titleDy));
      expect((titleDy - heartDy).abs(), lessThan(8));

      // Owner actions visible.
      expect(find.text('Edit article'), findsOneWidget);
      expect(find.text('Delete article'), findsOneWidget);

      // Post button disabled when empty or whitespace.
      expect(
        t
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Post'))
            .onPressed,
        isNull,
      );
      await t.enterText(find.byType(TextField).first, '   ');
      await t.pump();
      expect(
        t
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Post'))
            .onPressed,
        isNull,
      );

      // Post enabled with valid input.
      await t.ensureVisible(find.byType(TextField).first);
      await t.enterText(
        find.byType(TextField).first,
        'Great cauliflower recipe!',
      );
      await t.pump();
      expect(
        t
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Post'))
            .onPressed,
        isNotNull,
      );
      await t.ensureVisible(find.widgetWithText(FilledButton, 'Post'));
      await t.tap(find.widgetWithText(FilledButton, 'Post'));
      await t.pumpAndSettle();
      expect(find.text('Great cauliflower recipe!'), findsOneWidget);
      expect(find.text('Comments (2)'), findsOneWidget);

      // Inline reply validation & posting.
      await t.ensureVisible(find.text('Reply').first);
      await t.tap(find.text('Reply').first);
      await t.pumpAndSettle();
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Post reply'),
            )
            .onPressed,
        isNull,
      );
      await t.ensureVisible(find.byType(TextField).last);
      await t.enterText(find.byType(TextField).last, 'Trying this tonight.');
      await t.pump();
      await t.ensureVisible(find.widgetWithText(FilledButton, 'Post reply'));
      await t.tap(find.widgetWithText(FilledButton, 'Post reply'));
      await t.pumpAndSettle();
      expect(find.text('Trying this tonight.'), findsOneWidget);

      // Toggle article favorite heart & comment like independently.
      await t.tap(find.byTooltip('Save to favorites'));
      await t.pumpAndSettle();
      expect(controller.isSaved('mock-cauliflower'), isTrue);

      await t.ensureVisible(find.text('Like').first);
      await t.tap(find.text('Like').first);
      await t.pumpAndSettle();
      expect(find.text('Like (1)'), findsOneWidget);
    },
  );

  testWidgets('Article without comments shows No comments yet empty state', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);

    final controller = fixtureController(isAuthenticated: false);
    addTearDown(controller.dispose);

    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.base,
        home: ArticleDetailPage(
          articleId: 'mock-nutrition-labels',
          controller: controller,
        ),
      ),
    );
    await t.pumpAndSettle();

    expect(find.text('Comments (0)'), findsOneWidget);
    expect(find.text('No comments yet'), findsOneWidget);
    expect(find.text('Edit article'), findsNothing);
    expect(find.text('Delete article'), findsNothing);
  });

  testWidgets(
    'Delete confirmation dialog is centered and updates local state',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);

      final controller = fixtureController(
        isAuthenticated: true,
        currentUsername: 'Sasa',
      );
      addTearDown(controller.dispose);

      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.base,
          home: ArticleDetailPage(
            articleId: 'mock-cauliflower',
            controller: controller,
          ),
        ),
      );
      await t.pumpAndSettle();

      await t.ensureVisible(find.text('Delete article'));
      await t.tap(find.text('Delete article'));
      await t.pumpAndSettle();

      final dialogSurface = find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first;
      final rect = t.getRect(dialogSurface);
      expect(rect.center, const Offset(195, 422));
      expect(rect.height, lessThan(260));

      // Cancel preserves article.
      await t.tap(
        find.descendant(of: find.byType(Dialog), matching: find.text('Cancel')),
      );
      await t.pumpAndSettle();
      expect(controller.findById('mock-cauliflower'), isNotNull);

      // Confirm deletion removes article locally and renders Article deleted.
      await t.tap(find.text('Delete article'));
      await t.pumpAndSettle();
      await t.tap(
        find.descendant(of: find.byType(Dialog), matching: find.text('Delete')),
      );
      await t.pumpAndSettle();
      expect(controller.findById('mock-cauliflower'), isNull);
      expect(find.text('Article deleted.'), findsOneWidget);
      expect(find.text('All articles'), findsOneWidget);
    },
  );

  testWidgets('Create and Edit forms use bottom-aligned paired actions', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);

    await t.pumpWidget(
      MaterialApp(theme: AppTheme.base, home: const CreateArticlePage()),
    );
    await t.pumpAndSettle();

    expect(find.text('Write an article'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Publish article'), findsOneWidget);
    expect(
      t.getBottomLeft(find.widgetWithText(MobileAction, 'Publish article')).dy,
      828,
    );

    final sample = BlogFixtures.initialArticles().first;
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.base,
        home: EditArticlePage(article: sample),
      ),
    );
    await t.pumpAndSettle();

    expect(find.text('Edit article'), findsOneWidget);
    expect(find.text('Make the most of cauliflower'), findsWidgets);
    expect(find.text('Save changes'), findsOneWidget);
  });

  testWidgets('Blog landing and detail remain overflow-free across 6 widths', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final controller = fixtureController(
      isAuthenticated: true,
      currentUsername: 'Sasa',
    );
    addTearDown(controller.dispose);

    for (final width in [320.0, 390.0, 430.0, 768.0, 1024.0, 1440.0]) {
      t.view.physicalSize = Size(width, 844);
      await t.pumpWidget(_wrapWithShell(BlogPage(controller: controller)));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: 'Landing overflow at $width');

      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.base,
          home: ArticleDetailPage(
            articleId: 'mock-cauliflower',
            controller: controller,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: 'Detail overflow at $width');
    }
  });

  testWidgets('Loading and error states render distinctly from empty state', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);

    var retried = 0;
    final controller = fixtureController();
    addTearDown(controller.dispose);

    controller.setLoading(true);
    await t.pumpWidget(
      _wrapWithShell(
        BlogPage(controller: controller, onRetry: () => retried++),
      ),
    );
    await t.pump();
    expect(find.text('Loading articles...'), findsOneWidget);
    expect(find.text('No published articles yet'), findsNothing);

    controller.setError('Network error while refreshing.');
    await t.pumpAndSettle();
    expect(find.text('Unable to load articles'), findsOneWidget);
    expect(find.text('Network error while refreshing.'), findsOneWidget);
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(retried, 1);
  });

  testWidgets('SavedArticlesList handles empty, populated, and guest states', (
    t,
  ) async {
    final controller = fixtureController(
      isAuthenticated: true,
      currentUsername: 'Sasa',
    );
    addTearDown(controller.dispose);

    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.mobile,
        home: Scaffold(
          body: SavedArticlesList(
            controller: controller,
            onReadArticle: (_) {},
            onExploreBlog: () {},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('No saved articles yet'), findsOneWidget);
    expect(find.text('Browse articles'), findsOneWidget);

    controller.toggleSaved('mock-cauliflower');
    await t.pumpAndSettle();
    expect(find.text('Make the most of cauliflower'), findsOneWidget);

    controller.setViewerContext(isAuthenticated: false);
    await t.pumpAndSettle();
    expect(find.text('Sign in to view saved articles'), findsOneWidget);
  });

  testWidgets('Staff moderator sees Delete article without Edit article', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);

    final controller = fixtureController(
      isAuthenticated: true,
      currentUsername: 'StaffMod',
      isStaff: true,
    );
    addTearDown(controller.dispose);

    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.base,
        home: ArticleDetailPage(
          articleId: 'mock-cauliflower',
          controller: controller,
        ),
      ),
    );
    await t.pumpAndSettle();

    await t.scrollUntilVisible(
      find.text('Delete article'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Edit article'), findsNothing);
    expect(find.text('Delete article'), findsOneWidget);
  });
}
