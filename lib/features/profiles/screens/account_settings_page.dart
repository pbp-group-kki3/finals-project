import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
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
    await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const ChangePasswordPage()));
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
      Navigator.of(
        context,
      ).pop(const AccountSettingsResult(accountDeleted: true));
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

  Widget _buildReadOnlyField({
    required String label,
    required String value,
    required String placeholder,
  }) {
    final hasValue = value.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: MobileType.control.style()),
        const SizedBox(height: AppSpacing.micro),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.inset,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Text(
            hasValue ? value : placeholder,
            style: MobileType.body.style(
              hasValue ? AppColors.textPrimary : AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAccountDeletionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Account Deletion', style: MobileType.title.style()),
          const SizedBox(height: AppSpacing.micro),
          Text(
            'This action cannot be undone.',
            style: MobileType.secondary.style(AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.gap),
          SizedBox(
            width: double.infinity,
            child: MobileAction(
              'Delete account',
              _isDeleting ? null : _confirmAndDeleteAccount,
              style: MobileActionStyle.destructive,
            ),
          ),
        ],
      ),
    );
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
          action: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MobileAction(
                'Change password',
                _isDeleting ? null : _openChangePassword,
                style: MobileActionStyle.secondary,
              ),
              const SizedBox(height: AppSpacing.gap),
              MobileAction(
                'Edit details',
                _isDeleting ? null : _openEditAccount,
              ),
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.margin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null) ...[
                  SpoonFeedDangerNotice(message: _errorMessage!),
                  const SizedBox(height: AppSpacing.gap),
                ],
                _buildReadOnlyField(
                  label: 'Username',
                  value: _profile.username,
                  placeholder: 'Enter your username',
                ),
                const SizedBox(height: AppSpacing.gap),
                _buildReadOnlyField(
                  label: 'Email',
                  value: _profile.email,
                  placeholder: 'Enter your email',
                ),
                const SizedBox(height: AppSpacing.gap),
                _buildReadOnlyField(
                  label: 'Password',
                  value: '••••••••••••',
                  placeholder: '••••••••••••',
                ),
                const SizedBox(height: AppSpacing.gap),
                _buildAccountDeletionCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
