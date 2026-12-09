import 'package:flutter/material.dart';
import '../../profiles/screens/login_page.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_feedback.dart';

/// Shows the centered delete confirmation dialog using the shared dialog shell.
///
/// Returns `true` if the user confirms deletion, `false` otherwise.
Future<bool> showDeleteArticleDialog(
  BuildContext context, {
  required String articleTitle,
}) async {
  final result = await showSpoonFeedDialog<bool>(
    context,
    builder: (dialogContext) => SpoonFeedDialog(
      title: 'Delete article?',
      description:
          'Are you sure you want to delete "$articleTitle"? This action cannot be undone.',
      secondary: MobileAction(
        'Cancel',
        () => Navigator.of(dialogContext).pop(false),
        style: MobileActionStyle.secondary,
      ),
      primary: MobileAction(
        'Delete',
        () => Navigator.of(dialogContext).pop(true),
        style: MobileActionStyle.destructive,
      ),
    ),
  );
  return result ?? false;
}

/// Shows a lightweight authentication-required prompt when a guest triggers an
/// action that requires sign-in and no external auth callback is wired yet.
Future<void> showBlogAuthRequiredDialog(
  BuildContext context, {
  String description =
      'Sign in to write articles, save favorites, and join comments.',
}) {
  return showSpoonFeedDialog<bool>(
    context,
    builder: (dialogContext) => SpoonFeedDialog(
      title: 'Sign in required',
      description: description,
      secondary: MobileAction(
        'Cancel',
        () => Navigator.pop(dialogContext, false),
      ),
      primary: MobileAction('Log in', () => Navigator.pop(dialogContext, true)),
    ),
  ).then((login) async {
    if (login == true && context.mounted) {
      await Navigator.of(
        context,
      ).push<bool>(MaterialPageRoute(builder: (_) => const LoginPage()));
    }
  });
}
