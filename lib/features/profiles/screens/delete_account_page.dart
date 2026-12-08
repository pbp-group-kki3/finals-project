import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/mobile_tokens.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';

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
    return SpoonFeedProfileTheme(
      child: SpoonFeedSecondaryLayout(
        title: 'Delete your account?',
        action: SpoonFeedActionRow(
          secondary: MobileAction(
            'Keep account',
            _isDeleting ? null : () => Navigator.of(context).pop(false),
            style: MobileActionStyle.secondary,
          ),
          primary: MobileAction(
            'Delete account',
            _isDeleting ? null : _deleteAccount,
            style: MobileActionStyle.destructive,
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SpoonFeedDangerNotice(
                message:
                    'Deleting your account removes your profile and saved data. This action is permanent.',
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: AppSpacing.gap),
                SpoonFeedDangerNotice(message: _errorMessage!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
