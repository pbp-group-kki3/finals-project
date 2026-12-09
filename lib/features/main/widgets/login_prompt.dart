import 'package:flutter/material.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_feedback.dart';

/// Asks a guest to sign in before saving or comparing a product. [onLogin]
/// takes them to the Profile tab, which owns the login screen.
Future<void> showLoginPrompt(
  BuildContext context,
  String message,
  VoidCallback onLogin,
) {
  return showSpoonFeedDialog<void>(
    context,
    builder: (dialog) => SpoonFeedDialog(
      title: 'Log in to continue',
      description: message,
      primary: MobileAction('Log in', () {
        Navigator.pop(dialog);
        onLogin();
      }),
      secondary: MobileAction(
        'Not now',
        () => Navigator.pop(dialog),
        style: MobileActionStyle.secondary,
      ),
    ),
  );
}
