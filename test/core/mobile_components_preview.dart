import 'package:flutter/material.dart';
import 'package:spoonfed_mobile/core/theme/app_theme.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_actions.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_chips.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_feedback.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_layouts.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_search.dart';

void main() =>
    runApp(MaterialApp(theme: AppTheme.mobile, home: const CorePreview()));

class CorePreview extends StatefulWidget {
  const CorePreview({super.key});
  @override
  State<CorePreview> createState() => _CorePreviewState();
}

class _CorePreviewState extends State<CorePreview> {
  final query = TextEditingController();
  bool saved = false, selected = false;
  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final result = await showSpoonFeedDialog<bool>(
      context,
      builder: (context) => SpoonFeedDialog(
        title: 'Confirm selection',
        description: 'Apply this selection?',
        primary: MobileAction('Apply', () => Navigator.pop(context, true)),
        secondary: MobileAction(
          'Cancel',
          () => Navigator.pop(context, false),
          style: MobileActionStyle.secondary,
        ),
      ),
    );
    if (result == true && mounted) setState(() => saved = true);
  }

  @override
  Widget build(BuildContext context) => SpoonFeedSecondaryLayout(
    title: 'Component preview',
    metadata: 'Shared mobile controls',
    titleAction: SpoonFeedCollectionButton.bookmark(
      selected: saved,
      label: 'Save selection',
      onPressed: _open,
    ),
    action: SpoonFeedActionRow(
      primary: MobileAction('Apply', _open),
      secondary: MobileAction(
        'Clear',
        query.clear,
        style: MobileActionStyle.secondary,
      ),
    ),
    child: ListView(
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: SpoonFeedSearchField(
                controller: query,
                onSubmitted: (_) {},
              ),
            ),
            SpoonFeedAdjustmentButton(
              label: 'Adjust results',
              activeCount: 2,
              onPressed: _open,
            ),
          ],
        ),
        const SizedBox(height: 12),
        SpoonFeedChipGroup(
          children: [
            for (final label in ['Option', 'Selected', 'Disabled', 'Removable'])
              SpoonFeedChip(
                label: label,
                dense: true,
                selected: label == 'Selected' || label == 'Option' && selected,
                removable: label == 'Removable',
                onPressed: label == 'Disabled'
                    ? null
                    : () => setState(() => selected = !selected),
              ),
          ],
        ),
        const SizedBox(height: 12),
        SpoonFeedAuthenticationRequired(
          heading: 'Sign in required',
          description: 'Sign in to access your collection.',
          icon: Icons.bookmark_outline,
          onLogin: () {},
          onSignUp: () {},
        ),
      ],
    ),
  );
}
