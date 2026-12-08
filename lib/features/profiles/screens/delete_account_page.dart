import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/spoonfed_theme.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';

/// MB33 — Delete account screen (`/profiles/delete/`).
/// Displays the subtle red permanent-action warning card and deletes the
/// authenticated user + profile via `/api/auth/profile/delete/`.
class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  bool _isDeleting = false;
  String? _errorMessage;

  Future<void> _deleteAccount() async {
    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });

    try {
      final service = ProfileService(context.read<CookieRequest>());
      await service.deleteAccount();
      if (!mounted) return;
      showSpoonFeedSnackBar(context, 'Your account has been deleted.');
      Navigator.of(context).pop(true);
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not delete account.');
    } finally {
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SpoonFeedSubScreenScaffold(
      children: [
        Text('Delete your account?', style: SpoonFeedTextStyles.headingSerif),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        const SpoonFeedDangerNotice(
          message:
              'Deleting your account removes your profile and saved data. This action is permanent.',
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        if (_errorMessage != null) ...[
          SpoonFeedDangerNotice(message: _errorMessage!),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
        ],
        SpoonFeedButton(
          label: 'Delete account',
          variant: SpoonFeedButtonVariant.danger,
          isLoading: _isDeleting,
          onPressed: _deleteAccount,
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedButton(
          label: 'Keep account',
          variant: SpoonFeedButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
