import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/config/api_config.dart';
import 'comparison_models.dart';
import 'comparison_http.dart'
    if (dart.library.js_interop) 'comparison_http_web.dart';

class ComparisonFailure implements Exception {
  const ComparisonFailure(this.message, {this.authenticationRequired = false});
  final String message;
  final bool authenticationRequired;
  @override
  String toString() => message;
}

/// Product previews use ordered barcodes. Saved comparisons use an owner-scoped record ID.
abstract interface class ComparisonRepository {
  Future<ComparisonResult> preview(List<String> ids);
  Future<List<SavedComparison>> list();
  Future<SavedComparisonDetail> detail(int id);
  Future<SavedComparison> save(List<String> ids, String name, String notes);
  Future<SavedComparison> edit(int id, String name, String notes);
  Future<void> delete(int id);
}

/// Calls Django’s comparison endpoints using the same session as the rest of the app.
class ComparisonApi implements ComparisonRepository {
  ComparisonApi(
    this.session, {
    http.Client? client,
    this.baseUrl = ApiConfig.baseUrl,
  }) : _client = client ?? comparisonClient();
  final CookieRequest session;
  final http.Client _client;
  final String baseUrl;

  void close() => _client.close();

  Future<T> _request<T>(
    String method,
    String path,
    T Function(Object?) parse, {
    List<String>? ids,
    Map<String, Object>? payload,
    required Set<int> success,
  }) async {
    final uri = Uri.parse(baseUrl).replace(
      path: '/api/comparisons/$path',
      queryParameters: ids == null ? null : {'barcode': ids},
    );
    try {
      await session.init();
      final request = http.Request(method, uri)..followRedirects = false;
      request.headers['Accept'] = 'application/json';
      if (path.isNotEmpty) {
        if (!session.loggedIn) {
          throw const ComparisonFailure(
            'Log in to manage saved comparisons.',
            authenticationRequired: true,
          );
        }
        final cookies = session.headers['cookie'];
        if (!kIsWeb && cookies != null) request.headers['Cookie'] = cookies;
        if (method != 'GET') {
          final csrf = kIsWeb
              ? await _request<String>(
                  'GET',
                  'csrf/',
                  (data) => (data as Map)['token'] as String,
                  success: {200},
                )
              : session.cookies['csrftoken']?.value;
          if (csrf != null) request.headers['X-CSRFToken'] = csrf;
        }
      }
      if (payload != null) {
        request.bodyBytes = utf8.encode(jsonEncode(payload));
        request.headers['Content-Type'] = 'application/json';
      }
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 45));
      if (!success.contains(response.statusCode)) {
        Object? error;
        try {
          error = jsonDecode(utf8.decode(response.bodyBytes));
        } on FormatException {
          /* Non-JSON server error. */
        }
        final detail = error is Map ? error['detail'] : null;
        if (response.statusCode == 429) {
          final seconds = int.tryParse(response.headers['retry-after'] ?? '');
          throw ComparisonFailure(
            seconds != null && seconds > 0
                ? 'Too many requests. Try again in $seconds seconds.'
                : 'Too many requests. Try again shortly.',
          );
        }
        if (response.statusCode == 401 ||
            response.statusCode == 403 &&
                detail is String &&
                detail.toLowerCase().contains('authentication credentials')) {
          throw const ComparisonFailure(
            'Your session has expired. Log in again.',
            authenticationRequired: true,
          );
        }
        if (path == 'csrf/' && response.statusCode == 404) {
          throw const ComparisonFailure(
            'The server needs the saved-comparison CSRF update.',
          );
        }
        if (detail == 'Flutter origin is not trusted.') {
          throw const ComparisonFailure(
            'This app address is not configured for saving comparisons.',
          );
        }
        if (response.statusCode == 404) {
          throw const ComparisonFailure(
            'This saved comparison is unavailable.',
          );
        }
        if (response.statusCode == 403) {
          throw const ComparisonFailure(
            'The server could not authorize this request. Check your session and try again.',
          );
        }
        if (response.statusCode == 400 && error is Map) {
          final messages = error.values
              .expand((v) => v is List ? v.whereType<String>() : <String>[])
              .join(' ');
          throw ComparisonFailure(
            detail is String
                ? detail
                : messages.isEmpty
                ? 'Check the comparison details.'
                : messages,
          );
        }
        throw const ComparisonFailure(
          'Could not load comparison data. Try again.',
        );
      }
      return parse(
        response.statusCode == 204
            ? null
            : jsonDecode(utf8.decode(response.bodyBytes)),
      );
    } on TimeoutException {
      throw const ComparisonFailure('The request timed out. Try again.');
    } on http.ClientException {
      throw const ComparisonFailure('Could not reach SpoonFeed. Try again.');
    } on FormatException {
      throw const ComparisonFailure(
        'The server returned invalid comparison data.',
      );
    } on TypeError {
      throw const ComparisonFailure(
        'The server returned incomplete comparison data.',
      );
    }
  }

  @override
  Future<ComparisonResult> preview(List<String> ids) => _request(
    'GET',
    '',
    (v) => ComparisonResult.fromJson(v as Map<String, dynamic>, requested: ids),
    ids: ids,
    success: {200},
  );
  @override
  Future<List<SavedComparison>> list() => _request(
    'GET',
    'saved/',
    (v) => (v as List)
        .map((item) => SavedComparison.fromJson(item as Map<String, dynamic>))
        .toList(),
    success: {200},
  );
  @override
  Future<SavedComparisonDetail> detail(int id) =>
      _request('GET', 'saved/$id/', (v) {
        final json = v as Map<String, dynamic>;
        final record = SavedComparison.fromJson(json);
        return SavedComparisonDetail(
          record,
          ComparisonResult.fromJson(
            json,
            requested: record.products.map((p) => p.id).toList(),
          ),
        );
      }, success: {200});
  @override
  Future<SavedComparison> save(List<String> ids, String name, String notes) =>
      _request(
        'POST',
        'saved/',
        (v) => SavedComparison.fromJson(v as Map<String, dynamic>),
        payload: {'barcodes': ids, 'name': name, 'notes': notes},
        success: {200, 201},
      );
  @override
  Future<SavedComparison> edit(int id, String name, String notes) => _request(
    'PATCH',
    'saved/$id/',
    (v) => SavedComparison.fromJson(v as Map<String, dynamic>),
    payload: {'name': name, 'notes': notes},
    success: {200},
  );
  @override
  Future<void> delete(int id) =>
      _request('DELETE', 'saved/$id/', (_) {}, success: {204});
}
