import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';

/// Inline reply composer shown beneath a comment when Reply is selected.
class ReplyComposer extends StatefulWidget {
  const ReplyComposer({
    super.key,
    required this.onSubmit,
    required this.onCancel,
  });

  /// Returns `true` when the reply was accepted so the composer can close.
  final FutureOr<bool> Function(String body) onSubmit;
  final VoidCallback onCancel;

  @override
  State<ReplyComposer> createState() => _ReplyComposerState();
}

class _ReplyComposerState extends State<ReplyComposer> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final accepted = await widget.onSubmit(text);
    if (accepted && mounted && _controller.text.trim() == text) {
      _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _controller,
      builder: (context, value, _) {
        final canPost = value.text.trim().isNotEmpty;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.gap,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              minLines: 1,
              maxLines: 3,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) {
                if (canPost) _handleSubmit();
              },
              style: MobileType.body.style(),
              decoration: const InputDecoration(hintText: 'Write a reply...'),
            ),
            SpoonFeedActionRow(
              secondary: MobileAction(
                'Cancel',
                widget.onCancel,
                style: MobileActionStyle.secondary,
              ),
              primary: MobileAction(
                'Post reply',
                canPost ? _handleSubmit : null,
              ),
            ),
          ],
        );
      },
    );
  }
}
