import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../models/meal_comment.dart';
import 'figma_buttons.dart';

/// Community comments section matching Figma `Reference For Mobile` (`1147:11239–11246`).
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
          style: MobileType.section.style(AppColors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.gap),

        Text(
          'Your comment',
          style: MobileType.metadataStrong.style(AppColors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.gap),

        TextField(
          controller: _controller,
          focusNode: _focusNode,
          minLines: 1,
          maxLines: 4,
          maxLength: 1000,
          style: MobileType.body.style(AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: 'Share a thought about this meal',
            hintStyle: MobileType.body.style(AppColors.textTertiary),
            filled: true,
            fillColor: AppColors.bgSurface,
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.section,
              vertical: 14,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.control),
              borderSide: const BorderSide(
                color: AppColors.borderDefault,
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.control),
              borderSide: const BorderSide(
                color: AppColors.borderBrand,
                width: 1.5,
              ),
            ),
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

        SpoonFeedPrimaryButton(
          label: 'Post comment',
          onPressed: _handleSubmit,
          isLoading: widget.isSubmitting,
        ),

        if (widget.comments.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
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
