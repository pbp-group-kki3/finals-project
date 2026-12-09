import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_controls.dart';
import '../models/blog_article.dart';
import 'reply_composer.dart';

/// Displays a comment card with avatar, timestamp, Like, and inline Reply.
class CommentItem extends StatefulWidget {
  const CommentItem({
    super.key,
    required this.comment,
    required this.onToggleLike,
    required this.onPostReply,
  });

  final BlogComment comment;
  final ValueChanged<String> onToggleLike;
  final FutureOr<bool> Function(String parentCommentId, String body)
  onPostReply;

  @override
  State<CommentItem> createState() => _CommentItemState();
}

class _CommentItemState extends State<CommentItem> {
  bool _isReplying = false;

  void _toggleReplyComposer() {
    setState(() => _isReplying = !_isReplying);
  }

  Future<bool> _handleReplySubmit(String body) async {
    final accepted = await widget.onPostReply(widget.comment.id, body);
    if (accepted && mounted) {
      setState(() => _isReplying = false);
    }
    return accepted;
  }

  @override
  Widget build(BuildContext context) {
    final comment = widget.comment;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.inset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CommentHeader(comment: comment),
            const SizedBox(height: AppSpacing.gap),
            Text(comment.body, style: MobileType.reading.style()),
            const SizedBox(height: AppSpacing.micro),
            Wrap(
              spacing: AppSpacing.gap,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  onPressed: _toggleReplyComposer,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.gap,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(_isReplying ? 'Close reply' : 'Reply'),
                ),
                _CommentLikeButton(
                  isLiked: comment.isLiked,
                  likeCount: comment.likeCount,
                  onPressed: () => widget.onToggleLike(comment.id),
                ),
              ],
            ),
            if (_isReplying) ...[
              const SizedBox(height: AppSpacing.gap),
              ReplyComposer(
                onSubmit: _handleReplySubmit,
                onCancel: () => setState(() => _isReplying = false),
              ),
            ],
            if (comment.replies.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.inset),
              DecoratedBox(
                decoration: const BoxDecoration(
                  border: BorderDirectional(
                    start: BorderSide(color: AppColors.borderDefault, width: 2),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.inset,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.inset,
                    children: [
                      for (final reply in comment.replies)
                        _ReplyEntry(
                          reply: reply,
                          onToggleLike: () => widget.onToggleLike(reply.id),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CommentHeader extends StatelessWidget {
  const _CommentHeader({required this.comment});

  final BlogComment comment;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpacing.gap,
      children: [
        SpoonFeedAvatar(
          initials: comment.authorInitials,
          radius: 14,
          label: '${comment.authorName} avatar',
        ),
        Expanded(
          child: Text(
            '${comment.authorName} · ${formatBlogRelativeTime(comment.createdAt)}',
            style: MobileType.metadataStrong.style(AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _CommentLikeButton extends StatelessWidget {
  const _CommentLikeButton({
    required this.isLiked,
    required this.likeCount,
    required this.onPressed,
  });

  final bool isLiked;
  final int likeCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final label = likeCount > 0 ? 'Like ($likeCount)' : 'Like';
    return Semantics(
      selected: isLiked,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(
          isLiked ? Icons.favorite : Icons.favorite_border,
          size: 16,
          color: AppColors.brand,
        ),
        label: Text(
          label,
          style: (isLiked ? MobileType.strong : MobileType.control).style(
            AppColors.brand,
          ),
        ),
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gap),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
    );
  }
}

class _ReplyEntry extends StatelessWidget {
  const _ReplyEntry({required this.reply, required this.onToggleLike});

  final BlogComment reply;
  final VoidCallback onToggleLike;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CommentHeader(comment: reply),
        const SizedBox(height: AppSpacing.micro),
        Text(reply.body, style: MobileType.body.style()),
        const SizedBox(height: AppSpacing.micro),
        _CommentLikeButton(
          isLiked: reply.isLiked,
          likeCount: reply.likeCount,
          onPressed: onToggleLike,
        ),
      ],
    );
  }
}
