import 'package:flutter/material.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../../profiles/screens/login_page.dart';

/// Shows a shared SpoonFeedDialog prompting guests to log in, then pushes [LoginPage].
/// Returns `true` if the user successfully logged in.
Future<bool> promptFoodOfTheDayLogin(
  BuildContext context, {
  required String description,
}) async {
  final goLogin = await showSpoonFeedDialog<bool>(
    context,
    builder: (ctx) => SpoonFeedDialog(
      title: 'Log in required',
      description: description,
      primary: MobileAction('Log in', () => Navigator.of(ctx).pop(true)),
      secondary: MobileAction(
        'Cancel',
        () => Navigator.of(ctx).pop(false),
        style: MobileActionStyle.secondary,
      ),
    ),
  );
  if (goLogin != true || !context.mounted) return false;
  final loggedIn = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => LoginPage(subtitle: description),
    ),
  );
  return loggedIn == true;
}
