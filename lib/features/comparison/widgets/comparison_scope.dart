import 'dart:async';
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import '../controllers/comparison_controller.dart';
import '../services/comparison_api.dart';

/// Owns a controller only when the caller hasn't supplied its session scope.
class ComparisonScope extends StatelessWidget {
  const ComparisonScope({super.key, this.controller, required this.builder});
  final ComparisonController? controller;
  final Widget Function(BuildContext, ComparisonController) builder;
  @override
  Widget build(BuildContext context) {
    final existing = controller ?? context.watch<ComparisonController?>();
    if (existing != null) return builder(context, existing);
    final session = context.watch<CookieRequest>();
    return _SessionScope(
      key: ObjectKey(session),
      session: session,
      builder: builder,
    );
  }
}

class _SessionScope extends StatefulWidget {
  const _SessionScope({
    super.key,
    required this.session,
    required this.builder,
  });
  final CookieRequest session;
  final Widget Function(BuildContext, ComparisonController) builder;
  @override
  State<_SessionScope> createState() => _SessionScopeState();
}

class _SessionScopeState extends State<_SessionScope> {
  late final api = ComparisonApi(widget.session);
  late final store = ComparisonController(
    api,
    sessionIdentity: () {
      final s = widget.session;
      return s.loggedIn
          ? (s.cookies['sessionid']?.value, s.jsonData['username'], s.jsonData)
          : null;
    },
  );
  // The scope that creates the store also owns its session monitor and HTTP client.
  Timer? monitor;
  @override
  void initState() {
    super.initState();
    // CookieRequest has no auth-change notifier on this branch.
    widget.session.init().then((_) {
      if (mounted) store.syncSession();
    });
    monitor = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => store.syncSession(),
    );
  }

  @override
  void dispose() {
    monitor?.cancel();
    store.dispose();
    api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: store,
    child: Builder(builder: (context) => widget.builder(context, store)),
  );
}

/// Keeps a private dialog tied to the account that opened it.
Future<void> showComparisonSessionDialog(
  BuildContext context,
  ComparisonController store,
  Widget dialog,
) {
  final version = store.sessionVersion;
  return showDialog<void>(
    context: context,
    builder: (context) => ListenableBuilder(
      listenable: store,
      builder: (_, _) {
        if (version == store.sessionVersion) return dialog;
        return AlertDialog(
          content: const Text('Your session changed. Reopen the comparison.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    ),
  );
}
