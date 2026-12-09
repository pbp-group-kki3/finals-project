import 'dart:async';
import 'dart:convert';
import 'package:spoonfed_mobile/features/blog/controllers/blog_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:spoonfed_mobile/features/blog/data/blog_api.dart';

class _ViewerApi extends BlogApi {
  _ViewerApi(super.session, {required super.client});
  @override
  Future<Json> viewer() async => {
    'ok': true,
    'csrf': 'token',
    'viewer': {'id': 1, 'username': 'Owner', 'is_staff': false},
  };
}

void main() {
  test(
    'Online controller loads the server feed and waits for save confirmation',
    () async {
      final record = {
        'slug': 'real',
        'title': 'Real post',
        'author': {'username': 'Owner'},
        'topic': 'recycling',
        'summary': 'Test',
        'published_at': '2026-12-01T12:00:00Z',
        'is_saved': false,
        'comment_count': 0,
      };
      final pending = Completer<http.Response>();
      final api = _ViewerApi(
        CookieRequest()..initialized = true,
        client: MockClient((req) async {
          if (req.method == 'POST') return pending.future;
          return http.Response(
            jsonEncode({
              'ok': true,
              'articles': [record],
            }),
            200,
          );
        }),
      );
      final store = BlogController.online(api);
      addTearDown(store.dispose);
      final ready = Completer<void>();
      store.addListener(() {
        if (!store.isLoading && !ready.isCompleted) ready.complete();
      });
      await ready.future.timeout(const Duration(seconds: 2));
      expect(store.allArticles.single.id, 'real');
      expect(store.authoredArticles.single.title, 'Real post');
      final saving = store.saveHeart('real');
      expect(store.isSaved('real'), false);
      await expectLater(store.saveHeart('real'), throwsStateError);
      pending.complete(http.Response('{"ok":true,"is_saved":true}', 200));
      await saving;
      expect(store.isSaved('real'), true);
    },
  );
  test('Feed and detail decode their distinct representations', () {
    final json = {
      'slug': 'use-less',
      'title': 'Use less',
      'author': {'username': 'Qeela'},
      'topic': 'food_waste',
      'summary': 'Shopping',
      'published_at': '2026-10-01T12:00:00Z',
      'comment_count': 1,
    };
    expect(readArticle(json).totalCommentCount, 1);
    expect(
      readArticle({
        ...json,
        'body': 'Buy what you need',
        'comments': [
          {
            'id': 2,
            'user': {'username': 'Reader'},
            'text': 'Good idea',
            'created_at': json['published_at'],
            'like_count': 1,
            'is_liked': true,
            'replies': [],
          },
        ],
      }, detail: true).comments.single.isLiked,
      isTrue,
    );
  });
  test('Explicit save intent, CSRF header and validation failures', () async {
    final api = BlogApi(
      CookieRequest()..initialized = true,
      client: MockClient((r) async {
        expect(r.url.path, '/api/blog/articles/use-less/save/');
        expect(r.method, 'POST');
        expect(r.headers['X-CSRFToken'], 'test');
        final saved = jsonDecode(r.body)['saved'];
        return saved == 'true'
            ? http.Response('{"ok":true,"is_saved":true}', 200)
            : http.Response('{"detail":"Session expired"}', 403);
      }),
    );
    addTearDown(api.close);
    Future<Json> save(bool value) => api.send(
      'POST',
      'articles/use-less/save/',
      fields: {'saved': value.toString()},
      csrf: 'test',
    );
    expect((await save(true))['is_saved'], true);
    await expectLater(save(false), throwsFormatException);
  });
}