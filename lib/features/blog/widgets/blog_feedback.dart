import 'package:flutter/material.dart';
import '../../profiles/widgets/spoonfed_widgets.dart'
    show showSpoonFeedSnackBar;

Future<bool> blogAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } catch (error) {
    if (context.mounted) {
      showSpoonFeedSnackBar(context, error.toString(), isError: true);
    }
    return false;
  }
}
