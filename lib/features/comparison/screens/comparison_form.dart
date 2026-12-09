import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/mobile_controls.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../data/comparison_models.dart';

class ComparisonForm extends StatefulWidget {
  const ComparisonForm({super.key, this.record});
  final SavedComparison? record;
  @override
  State<ComparisonForm> createState() => _ComparisonFormState();
}

class _ComparisonFormState extends State<ComparisonForm> {
  late final _name = TextEditingController(text: widget.record?.name),
      _notes = TextEditingController(text: widget.record?.notes);
  bool _error = false;
  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.record == null ? 'Save comparison' : 'Edit comparison'),
    content: SizedBox(
      width: AppDimensions.maxFormWidth,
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
              if (_error && s.trim().isNotEmpty) setState(() => _error = false);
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
          const SizedBox(height: 8),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (_name.text.trim().isEmpty) {
            setState(() => _error = true);
            return;
          }
          Navigator.pop(context, (_name.text.trim(), _notes.text.trim()));
        },
        child: Text(widget.record == null ? 'Save' : 'Save changes'),
      ),
    ],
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
