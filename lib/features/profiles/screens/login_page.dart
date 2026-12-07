import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/spoonfed_theme.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  final VoidCallback onLoginSuccess;

  const LoginPage({
    super.key,
    required this.onLoginSuccess,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter both your username and password.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final service = ProfileService(context.read<CookieRequest>());
      await service.login(username: username, password: password);
      if (!mounted) return;
      showSpoonFeedSnackBar(context, 'Welcome back, $username!');
      widget.onLoginSuccess();
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Could not reach the server. Check ApiConfig.baseUrl and Django.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _openRegister() async {
    final registered = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const RegisterPage()),
    );
    if (registered == true && mounted) {
      showSpoonFeedSnackBar(
        context,
        'Account created! Please log in with your new credentials.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(SpoonFeedMetrics.spaceXl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Sign in', style: SpoonFeedTextStyles.headingSerif),
          const SizedBox(height: SpoonFeedMetrics.spaceSm),
          Text(
            'Log in to manage your dietary preferences, saved items, and viewing history.',
            style: SpoonFeedTextStyles.bodySmall,
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
          if (_errorMessage != null) ...[
            SpoonFeedDangerNotice(message: _errorMessage!),
            const SizedBox(height: SpoonFeedMetrics.spaceLg),
          ],
          SpoonFeedTextField(
            label: 'Username',
            placeholder: 'Enter your username',
            controller: _usernameController,
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
          SpoonFeedTextField(
            label: 'Password',
            placeholder: '••••••••',
            controller: _passwordController,
            obscureText: _obscurePassword,
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                color: SpoonFeedColors.textSecondary,
                size: 20,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
          SpoonFeedButton(
            label: 'Log in',
            variant: SpoonFeedButtonVariant.primary,
            isLoading: _isSubmitting,
            onPressed: _submit,
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceMd),
          SpoonFeedButton(
            label: 'Create an account',
            variant: SpoonFeedButtonVariant.secondary,
            onPressed: _openRegister,
          ),
        ],
      ),
    );
  }
}
