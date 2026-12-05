import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/meal_comment.dart';
import 'figma_buttons.dart';

/// Community comments section matching Figma MB14.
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

  @override
  void dispose() {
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Community comments',
          style: AppTypography.h3(color: AppColors.textPrimary),
        ),
        const SizedBox(height: 16),

        // Input Label matching Figma ("Your comment")
        Text(
          'Your comment',
          style: AppTypography.inputLabel(color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),

        // White input box matching Figma (h=48 min, r=12, 1.5px border #E2E5EC)
        TextField(
          controller: _controller,
          focusNode: _focusNode,
          minLines: 1,
          maxLines: 4,
          maxLength: 1000,
          style: AppTypography.inputText(color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: 'Share a thought about this meal',
            hintStyle: AppTypography.inputText(color: AppColors.textTertiary),
            filled: true,
            fillColor: AppColors.bgSurface,
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.borderDefault, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.borderBrand, width: 1.5),
            ),
          ),
        ),
        if (_inlineError != null) ...[
          const SizedBox(height: 6),
          Text(
            _inlineError!,
            style: AppTypography.caption(color: AppColors.danger),
          ),
        ],
        const SizedBox(height: 16),

        // Full-width "Post comment" primary button matching Figma
        SpoonFeedPrimaryButton(
          label: 'Post comment',
          onPressed: _handleSubmit,
          isLoading: widget.isSubmitting,
        ),

        if (widget.comments.isNotEmpty) ...[
          const SizedBox(height: 24),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.comments.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _buildCommentCard(context, widget.comments[index]),
          ),
        ],
      ],
    );
  }

  Widget _buildCommentCard(BuildContext context, MealComment comment) {
    final relative = _formatRelativeTime(comment.createdAt);
    final meta = relative.isNotEmpty ? '${comment.username} · $relative' : comment.username;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  meta,
                  style: AppTypography.bodySmall(color: AppColors.textSecondary),
                ),
              ),
              if (comment.isOwner && widget.onDeleteComment != null)
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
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
          const SizedBox(height: 6),
          Text(
            comment.text,
            style: AppTypography.body(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, int commentId) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete comment'),
        content: const Text('Are you sure you want to delete your comment?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              widget.onDeleteComment?.call(commentId);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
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
