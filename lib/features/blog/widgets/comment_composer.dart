import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_search.dart';

/// Inline comment input paired with a validation-aware Post action.
class CommentComposer extends StatefulWidget {
  const CommentComposer({super.key, required this.onSubmit});

  /// Returns `true` when the comment was accepted so the input can clear.
  final FutureOr<bool> Function(String body) onSubmit;

  @override
  State<CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends State<CommentComposer> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final accepted = await widget.onSubmit(text);
    if (accepted && mounted && _controller.text.trim() == text) {
      _controller.clear();
      _focusNode.unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _controller,
      builder: (context, value, _) {
        final canPost = value.text.trim().isNotEmpty;
        return SpoonFeedInlineAction(
          input: TextField(
            controller: _controller,
            focusNode: _focusNode,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) {
              if (canPost) _handleSubmit();
            },
            style: MobileType.body.style(),
            decoration: const InputDecoration(
              hintText: 'Share your thoughts...',
            ),
          ),
          action: MobileAction('Post', canPost ? _handleSubmit : null),
        );
      },
    );
  }
}
