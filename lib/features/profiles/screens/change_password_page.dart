import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/spoonfed_theme.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';

/// MB32 — Change password screen (`/password/`).
/// Mirrors Django's `change_password_view` validation and session hash update.
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final current = _currentController.text;
    final next = _newController.text;
    final confirm = _confirmController.text;

    if (current.isEmpty || next.isEmpty || confirm.isEmpty) {
      setState(() => _errorMessage = 'Please fill in all password fields.');
      return;
    }
    if (next != confirm) {
      setState(() => _errorMessage = 'New passwords do not match.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final service = ProfileService(context.read<CookieRequest>());
      await service.changePassword(
        currentPassword: current,
        newPassword: next,
        confirmPassword: confirm,
      );
      if (!mounted) return;
      showSpoonFeedSnackBar(context, 'Password changed successfully.');
      Navigator.of(context).pop(true);
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not change password.');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _visibilityToggle(bool obscured, VoidCallback toggle) {
    return IconButton(
      icon: Icon(
        obscured ? Icons.visibility_off : Icons.visibility,
        color: SpoonFeedColors.textSecondary,
        size: 20,
      ),
      onPressed: toggle,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SpoonFeedSubScreenScaffold(
      children: [
        Text('Change password', style: SpoonFeedTextStyles.headingSerif),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        if (_errorMessage != null) ...[
          SpoonFeedDangerNotice(message: _errorMessage!),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
        ],
        SpoonFeedTextField(
          label: 'Current password',
          placeholder: '••••••••',
          controller: _currentController,
          obscureText: _obscureCurrent,
          suffixIcon: _visibilityToggle(
            _obscureCurrent,
            () => setState(() => _obscureCurrent = !_obscureCurrent),
          ),
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedTextField(
          label: 'New password',
          placeholder: 'Enter a new password',
          controller: _newController,
          obscureText: _obscureNew,
          suffixIcon: _visibilityToggle(
            _obscureNew,
            () => setState(() => _obscureNew = !_obscureNew),
          ),
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedTextField(
          label: 'Confirm new password',
          placeholder: 'Repeat your new password',
          controller: _confirmController,
          obscureText: _obscureConfirm,
          suffixIcon: _visibilityToggle(
            _obscureConfirm,
            () => setState(() => _obscureConfirm = !_obscureConfirm),
          ),
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedButton(
          label: 'Change password',
          variant: SpoonFeedButtonVariant.primary,
          isLoading: _isSaving,
          onPressed: _submit,
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedButton(
          label: 'Cancel',
          variant: SpoonFeedButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
