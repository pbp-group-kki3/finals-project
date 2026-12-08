import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/mobile_tokens.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';
import 'change_password_page.dart';
import 'edit_account_page.dart';

class AccountSettingsResult {
  final UserProfile? updatedProfile;
  final bool accountDeleted;

  const AccountSettingsResult({
    this.updatedProfile,
    this.accountDeleted = false,
  });
}

class AccountSettingsPage extends StatefulWidget {
  final UserProfile initialProfile;

  const AccountSettingsPage({super.key, required this.initialProfile});

  @override
  State<AccountSettingsPage> createState() => _AccountSettingsPageState();
}

class _AccountSettingsPageState extends State<AccountSettingsPage> {
  late UserProfile _profile;
  bool _isDeleting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
  }

  Future<void> _openEditAccount() async {
    final updated = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(
        builder: (_) => EditAccountPage(initialProfile: _profile),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _profile = updated);
    }
  }

  Future<void> _openChangePassword() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ChangePasswordPage()),
    );
  }

  Future<void> _confirmAndDeleteAccount() async {
    final confirmed = await showSpoonFeedConfirmDialog(
      context,
      title: 'Delete your account?',
      description:
          'Deleting your account removes your profile and saved data. This action is permanent.',
      cancelLabel: 'Keep account',
      confirmLabel: 'Delete account',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });

    try {
      final service = ProfileService(context.read<CookieRequest>());
      await service.deleteAccount();
      if (!mounted) return;
      showSpoonFeedSnackBar(context, 'Your account has been deleted.');
      Navigator.of(context).pop(const AccountSettingsResult(accountDeleted: true));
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

  void _popWithProfile() {
    Navigator.of(context).pop(AccountSettingsResult(updatedProfile: _profile));
  }

  @override
  Widget build(BuildContext context) {
    return SpoonFeedProfileTheme(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _popWithProfile();
        },
        child: SpoonFeedSecondaryLayout(
          title: 'Account settings',
          onBack: _popWithProfile,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.margin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null) ...[
                  SpoonFeedDangerNotice(message: _errorMessage!),
                  const SizedBox(height: 10),
                ],
                SpoonFeedListItem(
                  title: 'Edit account',
                  detail: 'Photo, full name, birth date and domicile',
                  onTap: _openEditAccount,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: MobileAction(
                    'Change password',
                    _openChangePassword,
                    style: MobileActionStyle.secondary,
                  ),
                ),
                const SizedBox(height: 10),
                SpoonFeedDangerSubtleButton(
                  label: 'Delete account',
                  onPressed: _isDeleting ? null : _confirmAndDeleteAccount,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
