import 'package:flutter/painting.dart';

/// Topics supported by the SpoonFeed Blog module.
enum BlogTopic {
  all('All'),
  foodWaste('Food waste'),
  packaging('Packaging'),
  recycling('Recycling'),
  carbonFootprints('Carbon footprints'),
  sustainableShopping('Sustainable shopping'),
  nutritionLabels('Nutrition labels'),
  seasonalFood('Seasonal food');

  const BlogTopic(this.label);

  final String label;

  /// Publishable article topics (excludes [BlogTopic.all]).
  static List<BlogTopic> get articleTopics =>
      values.where((topic) => topic != all).toList(growable: false);
}

/// A comment or inline reply attached to a [BlogArticle].
class BlogComment {
  const BlogComment({
    required this.id,
    required this.authorName,
    required this.body,
    required this.createdAt,
    this.likeCount = 0,
    this.isLiked = false,
    this.replies = const [],
  });

  final String id;
  final String authorName;
  final String body;
  final DateTime createdAt;
  final int likeCount;
  final bool isLiked;
  final List<BlogComment> replies;

  /// Two-letter or single-letter uppercase initials for [SpoonFeedAvatar].
  String get authorInitials {
    final parts = authorName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  BlogComment copyWith({
    String? id,
    String? authorName,
    String? body,
    DateTime? createdAt,
    int? likeCount,
    bool? isLiked,
    List<BlogComment>? replies,
  }) {
    return BlogComment(
      id: id ?? this.id,
      authorName: authorName ?? this.authorName,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      likeCount: likeCount ?? this.likeCount,
      isLiked: isLiked ?? this.isLiked,
      replies: replies ?? this.replies,
    );
  }
}

/// Presentation model for a SpoonFeed Blog article.
class BlogArticle {
  const BlogArticle({
    required this.id,
    required this.title,
    required this.topic,
    required this.authorName,
    required this.body,
    required this.createdAt,
    this.summary = '',
    this.coverImage,
    this.coverImageLabel,
    this.serverCount,
    this.isFeatured = false,
    this.comments = const [],
  });

  final String id;
  final String title;
  final BlogTopic topic;
  final String authorName;
  final String summary;
  final String body;
  final DateTime createdAt;

  /// Optional image provider (used when real assets or network images exist).
  final ImageProvider? coverImage;

  /// Optional descriptive label for local cover-image placeholder preview.
  final String? coverImageLabel;

  final int? serverCount;
  final bool isFeatured;
  final List<BlogComment> comments;

  bool get hasCoverSlot => coverImage != null || coverImageLabel != null;

  /// Uses explicit [summary] when provided, otherwise derives a short excerpt
  /// from [body] without markdown subheading prefixes.
  String get displaySummary {
    final trimmed = summary.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final cleanLines = body
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'^##\s*'), '').trim())
        .where((line) => line.isNotEmpty);
    return cleanLines.isEmpty ? '' : cleanLines.first;
  }

  /// Counts top-level comments plus nested inline replies.
  int get totalCommentCount =>
      serverCount ??
      comments.fold<int>(
        0,
        (total, comment) => total + 1 + comment.replies.length,
      );

  BlogArticle copyWith({
    String? id,
    String? title,
    BlogTopic? topic,
    String? authorName,
    String? summary,
    String? body,
    DateTime? createdAt,
    ImageProvider? coverImage,
    bool clearCoverImage = false,
    String? coverImageLabel,
    bool clearCoverImageLabel = false,
    int? serverCount,
    bool? isFeatured,
    List<BlogComment>? comments,
  }) {
    return BlogArticle(
      id: id ?? this.id,
      title: title ?? this.title,
      topic: topic ?? this.topic,
      authorName: authorName ?? this.authorName,
      summary: summary ?? this.summary,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      coverImage: clearCoverImage ? null : (coverImage ?? this.coverImage),
      coverImageLabel: clearCoverImageLabel
          ? null
          : (coverImageLabel ?? this.coverImageLabel),
      serverCount: serverCount ?? this.serverCount,
      isFeatured: isFeatured ?? this.isFeatured,
      comments: comments ?? this.comments,
    );
  }
}

/// Content preserved when a reader bookmarks a post. Its source may later disappear.
class SavedBlogArticle {
  const SavedBlogArticle({
    required this.id,
    required this.sourceSlug,
    required this.content,
  });

  final int id;
  final String? sourceSlug;
  final BlogArticle content;
}

/// Formats relative timestamps concisely for comment items.
String formatBlogRelativeTime(DateTime timestamp, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final diff = reference.difference(timestamp);
  if (diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
}
