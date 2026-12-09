import 'package:flutter/material.dart';
import '../../profiles/screens/login_page.dart';
import '../../profiles/widgets/spoonfed_widgets.dart'
    show showSpoonFeedConfirmDialog;
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_feedback.dart';

/// Shows the centered delete confirmation dialog using the shared dialog shell.
///
/// Returns `true` if the user confirms deletion, `false` otherwise.
Future<bool> showDeleteArticleDialog(
  BuildContext context, {
  required String articleTitle,
  bool removeBookmark = false,
}) => showSpoonFeedConfirmDialog(
  context,
  title: 'Delete article?',
  description: removeBookmark
      ? 'Permanently delete "$articleTitle" and remove it from your saved articles?'
      : 'Permanently delete "$articleTitle"?',
  confirmLabel: 'Delete',
);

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
