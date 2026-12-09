import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import '../../../core/config/api_config.dart';
import '../models/blog_article.dart';

typedef Json = Map<String, dynamic>;
const topicKeys = {
  BlogTopic.foodWaste: 'food_waste',
  BlogTopic.packaging: 'packaging',
  BlogTopic.recycling: 'recycling',
  BlogTopic.carbonFootprints: 'carbon_footprints',
  BlogTopic.sustainableShopping: 'sustainable_shopping',
  BlogTopic.nutritionLabels: 'nutrition_labels',
  BlogTopic.seasonalFood: 'seasonal_food',
};

BlogComment readComment(Json j) => BlogComment(
  id: (j['id'] as int).toString(),
  authorName: j['user']['username'] as String,
  body: j['text'] as String,
  createdAt: DateTime.parse(j['created_at'] as String),
  likeCount: j['like_count'] as int,
  isLiked: j['is_liked'] as bool,
  replies: [
    for (final r in (j['replies'] as List? ?? [])) readComment(r as Json),
  ],
);

BlogArticle readArticle(Json j, {bool detail = false}) {
  final image = j['cover_image'] as String?;
  return BlogArticle(
    id: j['slug'] as String,
    title: j['title'] as String,
    topic: topicKeys.entries.singleWhere((e) => e.value == j['topic']).key,
    authorName: j['author']['username'] as String,
    summary: j['summary'] as String,
    body: detail ? j['body'] as String : '',
    createdAt: DateTime.parse(j['published_at'] as String),
    serverCount: j['comment_count'] as int,
    coverImage: image == null
        ? null
        : NetworkImage(Uri.parse(ApiConfig.baseUrl).resolve(image).toString()),
    comments: detail
        ? [for (final r in j['comments'] as List) readComment(r as Json)]
        : const [],
  );
}

class BlogHttpException extends FormatException {
  const BlogHttpException(this.statusCode, String message) : super(message);
  final int statusCode;
}

class BlogApi {
  BlogApi(this.session, {http.Client? client})
    : client = client ?? http.Client() {
    if (kIsWeb && client == null) {
      (this.client as dynamic).withCredentials = true;
    }
  }
  final CookieRequest session;
  final http.Client client;
  void close() => client.close();
  Future<Json> send(
    String method,
    String path, {
    Map<String, String>? fields,
    XFile? cover,
    String? csrf,
  }) async {
    await session.init();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/blog/$path');
    final http.BaseRequest req;
    if (cover != null) {
      req = http.MultipartRequest(method, uri)
        ..fields.addAll(fields!)
        ..files.add(
          http.MultipartFile.fromBytes(
            'cover_image',
            await cover.readAsBytes(),
            filename: cover.name,
          ),
        );
    } else {
      final r = http.Request(method, uri);
      if (fields != null) {
        r.headers['Content-Type'] = 'application/json';
        r.body = jsonEncode(fields);
      }
      req = r;
    }
    req.headers['Accept'] = 'application/json';
    if (!kIsWeb && session.headers['cookie'] != null) {
      req.headers['Cookie'] = session.headers['cookie']!;
    }
    if (csrf != null) req.headers['X-CSRFToken'] = csrf;
    final response = await client
        .send(req)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 30));
    Object? data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw FormatException(
        'Blog returned HTTP ${response.statusCode}. Check the API address.',
      );
    }
    if (data is! Json) {
      throw const FormatException('Expected a Blog JSON object.');
    }
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        data['ok'] != true) {
      throw BlogHttpException(
        response.statusCode,
        'HTTP ${response.statusCode}: ${data["errors"] ?? data["message"] ?? data["detail"] ?? "Request failed"}',
      );
    }
    return data;
  }

  Future<Json> viewer() async {
    // CookieRequest retains the CSRF cookie returned on native platforms.
    if (!kIsWeb) {
      await session.init();
      final r = await session
          .get('${ApiConfig.baseUrl}/api/blog/session/')
          .timeout(const Duration(seconds: 30));
      if (r is! Json || r['ok'] != true) {
        throw const FormatException('Could not verify the Blog session.');
      }
      return r;
    }
    return send('GET', 'session/');
  }

  Future<List<Json>> saved() async =>
      ((await send('GET', 'saved/'))['saved_articles'] as List).cast<Json>();
  Future<SavedBlogArticle> savedArticle(int id) async {
    final record = (await snapshot(id))['saved_article'] as Json;
    final data = record['snapshot_data'] as Json;
    final slug = record['article_slug'] as String?;
    final cover = record['cover_image'] as String?;
    return SavedBlogArticle(
      id: record['id'] as int,
      sourceSlug: slug,
      content: BlogArticle(
        id: slug ?? 'saved/$id',
        title: data['title'] as String,
        topic: topicKeys.entries
            .singleWhere((entry) => entry.value == data['topic'])
            .key,
        authorName: data['author_name'] as String,
        summary: data['summary'] as String? ?? '',
        body: data['body'] as String,
        createdAt: DateTime.parse(
          (data['published_at'] ?? record['created_at']) as String,
        ),
        coverImage: cover == null || cover.isEmpty
            ? null
            : NetworkImage(
                Uri.parse(ApiConfig.baseUrl).resolve(cover).toString(),
              ),
      ),
    );
  }

  Future<Json> snapshot(int id) => send('GET', 'saved/$id/');
}
