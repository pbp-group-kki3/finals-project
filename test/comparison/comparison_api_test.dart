import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:spoonfed_mobile/features/comparison/controllers/comparison_controller.dart';
import 'package:spoonfed_mobile/features/comparison/services/comparison_api.dart';
import 'package:spoonfed_mobile/features/comparison/services/comparison_fixtures.dart';
import 'package:spoonfed_mobile/features/comparison/services/comparison_models.dart';
import 'fixture_repository.dart';

class _SlowRepository extends FixtureRepository {
  final pending = Completer<List<SavedComparison>>();
  @override
  Future<List<SavedComparison>> list() => pending.future;
}

void main() {
  final record = {
    'id': 7,
    'name': 'Pair',
    'notes': '',
    'created_at': '2026-12-09T00:00:00Z',
    'barcodes': ['001', '002'],
  };
  test(
    'HTTP requests preserve identifiers, session, methods and metadata-only edits',
    () async {
      final requests = <http.Request>[];
      final session = CookieRequest()
        ..initialized = true
        ..loggedIn = true
        ..headers = {'cookie': 'sessionid=test'};
      final api = ComparisonApi(
        session,
        client: MockClient((req) async {
          if (req.url.path.endsWith('/csrf/')) {
            expect(req.method, 'GET');
            return http.Response('{"token":"test-token"}', 200);
          }
          requests.add(req);
          if (req.method == 'DELETE') return http.Response('', 204);
          if (req.method == 'GET') {
            return http.Response(jsonEncode([record]), 200);
          }
          return http.Response(
            jsonEncode(record),
            req.method == 'POST' ? 201 : 200,
          );
        }),
      );
      addTearDown(api.close);
      expect((await api.save(['001', '002'], 'Pair', '')).id, 7);
      expect((await api.edit(7, 'New', 'Notes')).createdAt!.isUtc, isTrue);
      expect((await api.list()).single.products.first.id, '001');
      await api.delete(7);
      expect(requests.map((r) => r.method), ['POST', 'PATCH', 'GET', 'DELETE']);
      expect(requests.first.headers['content-type'], 'application/json');
      if (kIsWeb) {
        for (final request in requests.where((r) => r.method != 'GET')) {
          expect(request.headers['X-CSRFToken'], 'test-token');
          expect(request.headers['cookie'], isNull);
        }
      } else {
        expect(requests.first.headers['cookie'], 'sessionid=test');
      }
      expect(jsonDecode(requests.first.body), {
        'barcodes': ['001', '002'],
        'name': 'Pair',
        'notes': '',
      });
      expect(jsonDecode(requests[1].body), {'name': 'New', 'notes': 'Notes'});
      expect(requests.last.url.path, '/api/comparisons/saved/7/');
    },
  );
  test('preview preserves query order and rejects misaligned cells', () async {
    final api = ComparisonApi(
      CookieRequest()..initialized = true,
      client: MockClient((r) async {
        expect(r.url.queryParametersAll['barcode'], ['002', '001']);
        return http.Response(
          jsonEncode({
            'products': [
              for (final id in ['002', '001'])
                {'barcode': id, 'name': id, 'brand': '', 'image_url': null},
            ],
            'unavailable_barcodes': [],
            'sections': [
              {
                'title': 'Scores',
                'rows': [
                  {
                    'label': 'Green-Score',
                    'cells': [{}],
                  },
                ],
              },
            ],
          }),
          200,
        );
      }),
    );
    addTearDown(api.close);
    await expectLater(
      api.preview(['002', '001']),
      throwsA(isA<ComparisonFailure>()),
    );
  });
  test(
    'validation, expiry, CSRF rejection and invalid responses remain failures',
    () async {
      for (final (status, body, expired) in [
        (400, '{"name":["Enter a name."]}', false),
        (
          403,
          '{"detail":"Authentication credentials were not provided."}',
          true,
        ),
        (403, '{"detail":"CSRF Failed"}', false),
        (500, 'Internal Server Error', false),
        (200, '{}', false),
      ]) {
        final api = ComparisonApi(
          CookieRequest()
            ..initialized = true
            ..loggedIn = true,
          client: MockClient((_) async => http.Response(body, status)),
        );
        await expectLater(
          api.list(),
          throwsA(
            isA<ComparisonFailure>().having(
              (e) => e.authenticationRequired,
              'session expired',
              expired,
            ),
          ),
        );
        api.close();
      }
    },
  );
  test(
    'throttled preview explains when to retry with or without a header',
    () async {
      for (final (headers, message) in [
        ({'retry-after': '30'}, 'Too many requests. Try again in 30 seconds.'),
        (<String, String>{}, 'Too many requests. Try again shortly.'),
      ]) {
        final api = ComparisonApi(
          CookieRequest()..initialized = true,
          client: MockClient(
            (_) async => http.Response('{}', 429, headers: headers),
          ),
        );
        addTearDown(api.close);
        await expectLater(
          api.preview(['001', '002']),
          throwsA(
            isA<ComparisonFailure>().having(
              (e) => e.message,
              'message',
              message,
            ),
          ),
        );
      }
    },
  );
  test('account change discards private records and late results', () async {
    String? owner = 'one';
    final api = _SlowRepository();
    final store = ComparisonController(api, sessionIdentity: () => owner);
    addTearDown(store.dispose);
    for (final p in fixtureProducts.take(2)) {
      store.add(p);
    }
    await store.save('Private', '');
    final pending = store.loadCollection();
    owner = 'two';
    store.syncSession();
    expect(store.saved, isEmpty);
    expect(store.isSaved, isFalse);
    api.pending.complete(api.records.values.toList());
    await expectLater(pending, throwsA(isA<ComparisonFailure>()));
    expect(store.saved, isEmpty);
    owner = null;
    await expectLater(
      store.save('Private', ''),
      throwsA(isA<ComparisonFailure>()),
    );
  });
}
