import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:spoonfed_mobile/features/blog/controllers/blog_controller.dart';
import 'package:spoonfed_mobile/features/blog/data/blog_api.dart';
import 'package:spoonfed_mobile/features/profiles/screens/saved_collection_page.dart';

class _Session extends CookieRequest {
  bool saved = true;
  _Session() {
    initialized = true;
    loggedIn = true;
  }

  @override
  Future<dynamic> get(String url) async => {
    'items': [
      if (saved)
        {
          'item_type': 'article',
          'open_url': '/blog/saved/17/',
          'title': 'Saved title',
        },
    ],
  };
}

class _Api extends BlogApi {
  _Api(this.account, {required this.owner, required this.available})
    : super(account);
  final _Session account;
  final bool owner;
  bool available;
  bool failSourceDelete = false;
  bool failBookmarkDelete = false;
  String liveTitle = 'Updated live title';

  @override
  Future<Json> viewer() async => {
    'viewer': {
      'id': 1,
      'username': owner ? 'Author' : 'Reader',
      'is_staff': true,
    },
    'csrf': 'token',
  };

  @override
  Future<Json> send(
    String method,
    String path, {
    Map<String, String>? fields,
    cover,
    String? csrf,
  }) async {
    const date = '2026-12-01T00:00:00Z';
    switch ((method, path)) {
      case ('GET', 'articles/' || 'articles/?mine=true'):
        return {'articles': []};
      case ('GET', 'saved/'):
        return {
          'saved_articles': [
            if (account.saved)
              {'id': 17, 'article_slug': available ? 'original' : null},
          ],
        };
      case ('GET', 'saved/17/'):
        return {
          'saved_article': {
            'id': 17,
            'article_slug': available ? 'original' : null,
            'created_at': date,
            'snapshot_data': {
              'title': 'Saved title',
              'topic': 'packaging',
              'author_name': 'Author',
              'body': 'Frozen body',
            },
          },
        };
      case ('PATCH' || 'GET', 'articles/original/'):
        if (method == 'PATCH') liveTitle = fields!['title']!;
        return {
          'article': {
            'slug': 'original',
            'title': liveTitle,
            'topic': 'packaging',
            'summary': 'A summary',
            'body': 'The live article body',
            'author': {'username': 'Author'},
            'published_at': date,
            'comment_count': 0,
            'comments': [],
            'can_edit': owner,
            'can_delete': true,
            'is_saved': account.saved,
            'is_published': available,
          },
        };
      case ('DELETE', 'articles/original/'):
        if (failSourceDelete) throw StateError('Could not delete article.');
        available = false;
        return {'ok': true};
      case ('POST', 'articles/original/save/'):
        account.saved = fields!['saved'] == 'true';
        return {'is_saved': account.saved};
      case ('DELETE', 'saved/17/'):
        if (failBookmarkDelete) throw StateError('Could not remove bookmark.');
        account.saved = false;
        return {'ok': true};
      default:
        throw StateError('Unexpected $method $path');
    }
  }
}

void main() {
  Future<_Api> open(
    WidgetTester tester, {
    required bool owner,
    bool available = true,
  }) async {
    final session = _Session();
    final api = _Api(session, owner: owner, available: available);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<CookieRequest>.value(value: session),
          ChangeNotifierProvider(create: (_) => BlogController.online(api)),
        ],
        child: const MaterialApp(
          home: SavedCollectionPage(initialCategory: 'article'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved title'));
    await tester.pumpAndSettle();
    expect(find.text('Frozen body'), findsOneWidget);
    return api;
  }

  testWidgets(
    'A reader can unsave and re-save a snapshot but cannot manage the source',
    (tester) async {
      final api = await open(tester, owner: false);
      expect(find.text('Edit article'), findsNothing);
      expect(find.text('Delete article'), findsNothing);
      for (final label in [
        'Remove from saved articles',
        'Save to favorites',
        'Remove from saved articles',
      ]) {
        await tester.tap(find.byTooltip(label));
        await tester.pumpAndSettle();
      }
      expect(api.account.saved, isFalse);
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.text('No saved articles'), findsOneWidget);
    },
  );

  testWidgets(
    'Author edits the current source and can delete it from the snapshot',
    (tester) async {
      final api = await open(tester, owner: true);
      await tester.tap(find.text('Edit article'));
      await tester.pumpAndSettle();
      expect(find.text('The live article body'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Edited title');
      await tester.ensureVisible(find.text('Save changes'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(api.liveTitle, 'Edited title');
      expect(find.text('Frozen body'), findsOneWidget);
      await tester.tap(find.text('Delete article'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(api.available, isFalse);
      expect(api.account.saved, isFalse);
      expect(find.text('No saved articles'), findsOneWidget);
      expect(find.text('Article deleted successfully.'), findsOneWidget);
    },
  );

  testWidgets(
    'Cancel or rejected source deletion keeps the article and the bookmark',
    (tester) async {
      final api = await open(tester, owner: true);
      await tester.tap(find.text('Delete article'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(api.available && api.account.saved, isTrue);
      api.failSourceDelete = true;
      await tester.tap(find.text('Delete article'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Frozen body'), findsOneWidget);
      expect(api.available && api.account.saved, isTrue);
      expect(find.text('Article deleted successfully.'), findsNothing);
    },
  );

  testWidgets(
    'Reports an incomplete bookmark removal and allows retry from Saved',
    (tester) async {
      final api = await open(tester, owner: true);
      api.failBookmarkDelete = true;
      await tester.tap(find.text('Delete article'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(api.available, isFalse);
      expect(api.account.saved, isTrue);
      expect(
        find.text(
          'Article deleted. Open Saved articles to remove the remaining copy.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Saved title'));
      await tester.pumpAndSettle();
      api.failBookmarkDelete = false;
      await tester.tap(find.byTooltip('Remove from saved articles'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(find.text('No saved articles'), findsOneWidget);
    },
  );

  testWidgets(
    'After source deletion the saved copy still opens and can be removed',
    (tester) async {
      final api = await open(tester, owner: true, available: false);
      expect(find.text('Edit article'), findsNothing);
      expect(find.text('Delete article'), findsNothing);
      await tester.tap(find.byTooltip('Remove from saved articles'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(api.account.saved, isTrue);
      await tester.tap(find.byTooltip('Remove from saved articles'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(find.text('Article removed from Saved.'), findsOneWidget);
      expect(api.account.saved, isFalse);
      expect(find.text('No saved articles'), findsOneWidget);
    },
  );
}
