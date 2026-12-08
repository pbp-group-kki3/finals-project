import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../../../core/widgets/mobile_search.dart';
import '../models/meal_comment.dart';

/// Comments section with inline composer matching Figma `03 — Food of the Day` (`1147:11196`).
class CommentSection extends StatefulWidget {
  final List<MealComment> comments;
  final Future<void> Function(String text) onPostComment;
  final Future<void> Function(int commentId)? onDeleteComment;
  final bool isSubmitting;

  const CommentSection({
    super.key,
    required this.comments,
    required this.onPostComment,
    this.onDeleteComment,
    this.isSubmitting = false,
  });

  @override
  State<CommentSection> createState() => _CommentSectionState();
}

class _CommentSectionState extends State<CommentSection> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String? _inlineError;

  bool get _canPost =>
      _controller.text.trim().length >= 2 && !widget.isSubmitting;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final text = _controller.text.trim();
    if (text.length < 2) {
      setState(() => _inlineError = 'Comment must be at least 2 characters.');
      return;
    }
    if (text.length > 1000) {
      setState(() => _inlineError = 'Comment cannot exceed 1000 characters.');
      return;
    }

    setState(() => _inlineError = null);
    try {
      await widget.onPostComment(text);
      _controller.clear();
      _focusNode.unfocus();
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      setState(() => _inlineError = msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPost = _canPost;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Comments',
          style: MobileType.section.style(AppColors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.gap),

        // Inline Comment Composer matching Figma `1412:22128` (`h=44`, `gap=6`)
        SpoonFeedInlineAction(
          input: SizedBox(
            height: AppDimensions.touch,
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              maxLines: 1,
              maxLength: 1000,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) {
                if (canPost) _handleSubmit();
              },
              style: MobileType.body.style(AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Share your thoughts…',
                hintStyle: MobileType.body.style(AppColors.textMuted),
                filled: true,
                fillColor: AppColors.bgSurface,
                counterText: '',
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: AppColors.borderDefault,
                    width: 1,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: AppColors.borderBrand,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          action: MobileAction(
            widget.isSubmitting ? '...' : 'Post',
            canPost ? _handleSubmit : null,
          ),
        ),

        if (_inlineError != null) ...[
          const SizedBox(height: AppSpacing.micro),
          Text(
            _inlineError!,
            style: MobileType.metadata.style(AppColors.danger),
          ),
        ],
        const SizedBox(height: AppSpacing.gap),

        if (widget.comments.isEmpty)
          const SpoonFeedEmptyState(
            heading: 'No comments yet',
            description: 'Share a thought about this recipe.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.comments.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: AppSpacing.gap),
            itemBuilder: (context, index) =>
                _buildCommentCard(context, widget.comments[index]),
          ),
      ],
    );
  }

  Widget _buildCommentCard(BuildContext context, MealComment comment) {
    final relative = _formatRelativeTime(comment.createdAt);
    final meta = relative.isNotEmpty
        ? '${comment.username} · $relative'
        : comment.username;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.section),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  meta,
                  style: MobileType.body.style(AppColors.textSecondary),
                ),
              ),
              if (comment.isOwner && widget.onDeleteComment != null)
                IconButton(
                  icon: const Icon(
                    AppIcons.delete,
                    size: 18,
                    color: AppColors.danger,
                  ),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Delete comment',
                  onPressed: () => _confirmDelete(context, comment.id),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.micro),
          Text(
            comment.text,
            style: MobileType.body.style(AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, int commentId) {
    showSpoonFeedDialog<void>(
      context,
      builder: (dialogCtx) => SpoonFeedDialog(
        title: 'Delete comment',
        description: 'Are you sure you want to delete your comment?',
        primary: MobileAction(
          'Delete',
          () {
            Navigator.pop(dialogCtx);
            widget.onDeleteComment?.call(commentId);
          },
          style: MobileActionStyle.destructive,
        ),
        secondary: MobileAction(
          'Cancel',
          () => Navigator.pop(dialogCtx),
          style: MobileActionStyle.secondary,
        ),
      ),
    );
  }

  String _formatRelativeTime(DateTime? date) {
    if (date == null) return '';
    final difference = DateTime.now().difference(date);
    if (difference.inSeconds < 60) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }
}
