import 'package:flutter/material.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_feedback.dart';

/// Confirmation dialog matching the shared design system and Figma `1147:13121`.
Future<bool?> showRemoveSavedMealSheet(BuildContext context) {
  return showSpoonFeedDialog<bool>(
    context,
    builder: (ctx) => SpoonFeedDialog(
      title: 'Remove saved meal?',
      description: 'Remove this item from your saved collection?',
      primary: MobileAction(
        'Remove meal',
        () => Navigator.of(ctx).pop(true),
        style: MobileActionStyle.destructive,
      ),
      secondary: MobileAction(
        'Cancel',
        () => Navigator.of(ctx).pop(false),
        style: MobileActionStyle.secondary,
      ),
    ),
  );
}
