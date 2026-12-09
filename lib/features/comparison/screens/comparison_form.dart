import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/mobile_controls.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../services/comparison_models.dart';
import '../services/comparison_api.dart';

/// Edits the name and notes for a new or saved lineup. A failed save keeps the draft open.
class ComparisonForm extends StatefulWidget {
  const ComparisonForm({super.key, this.record, required this.submit});
  final Future<void> Function(String, String) submit;
  final SavedComparison? record;
  @override
  State<ComparisonForm> createState() => _ComparisonFormState();
}

class _ComparisonFormState extends State<ComparisonForm> {
  late final _name = TextEditingController(text: widget.record?.name),
      _notes = TextEditingController(text: widget.record?.notes);
  bool _error = false;
  bool _busy = false;
  String? _failure;

  Future<void> _submit() async {
    if (_busy) return;
    final name = _name.text.trim();
    final notes = _notes.text.trim();
    if (name.isEmpty) {
      setState(() => _error = true);
      return;
    }
    if (name.runes.length > 150 || notes.runes.length > 2000) {
      setState(
        () => _failure =
            'Use up to 150 characters for the name and 2,000 for notes.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      await widget.submit(name, notes);
      if (mounted) Navigator.pop(context);
    } on ComparisonFailure catch (error) {
      if (mounted) {
        setState(() {
          _failure = error.message;
          _busy = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      scrollable: true,
      title: Text(
        widget.record == null ? 'Save comparison' : 'Edit comparison',
      ),
      content: SizedBox(
        width: AppDimensions.maxFormWidth,
        child: AbsorbPointer(
          absorbing: _busy,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.record == null) ...[
                const Text('Save this comparison to your collection.'),
                const SizedBox(height: AppSpacing.inset),
              ],
              SpoonFeedField(
                label: 'Comparison name *',
                hint: 'Enter a comparison name',
                controller: _name,
                onChanged: (s) {
                  if (_error && s.trim().isNotEmpty) {
                    setState(() => _error = false);
                  }
                },
              ),
              if (_error)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    'Enter a comparison name.',
                    style: TextStyle(color: AppColors.danger),
                  ),
                ),
              const SizedBox(height: 8),
              SpoonFeedField(
                label: 'Notes (optional)',
                hint: 'Add a note',
                controller: _notes,
              ),
              if (_failure != null)
                Text(_failure!, style: TextStyle(color: AppColors.danger)),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(
            _busy
                ? 'Saving…'
                : widget.record == null
                ? 'Save'
                : 'Save changes',
          ),
        ),
      ],
    ),
  );
}

Future<bool> confirmComparisonRemoval(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          SpoonFeedDestructiveButton(
            label: action,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    ) ??
    false;
