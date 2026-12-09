import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  final VoidCallback? onLoginSuccess;
  final String subtitle;

  const LoginPage({
    super.key,
    this.onLoginSuccess,
    this.subtitle =
        'Log in to view your profile, preferences and saved items.',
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
      widget.onLoginSuccess?.call();
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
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
    final registered = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const RegisterPage()));
    if (registered == true && mounted) {
      showSpoonFeedSnackBar(
        context,
        'Account created! Please log in with your new credentials.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _errorMessage != null;
    return SpoonFeedProfileTheme(
      child: Scaffold(
        backgroundColor: AppColors.bgCanvas,
        bottomNavigationBar: SpoonFeedStackedActions(
          primary: MobileAction(
            hasError ? 'Try again' : 'Log in',
            _isSubmitting ? null : _submit,
          ),
          secondary: MobileAction(
            hasError ? 'Browse as guest' : 'Sign up',
            _isSubmitting
                ? null
                : hasError
                ? () => Navigator.of(context).maybePop(false)
                : _openRegister,
            style: MobileActionStyle.secondary,
          ),
        ),
        body: SpoonFeedAuthLayout(
          supportingText: 'Healthy & Sustainable\nLiving, Made Easy.',
          onBack: () => Navigator.of(context).maybePop(false),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Log in',
                style: hasError
                    ? MobileType.page.style()
                    : MobileType.editorialHeading.style(),
              ),
              if (!hasError) ...[
                const SizedBox(height: AppSpacing.gap),
                Text(
                  widget.subtitle,
                  style: MobileType.body.style(AppColors.textMuted),
                ),
              ],
              const SizedBox(height: AppSpacing.gap),
              if (hasError) ...[
                SpoonFeedDangerNotice(message: _errorMessage!),
                const SizedBox(height: AppSpacing.gap),
              ],
              SpoonFeedTextField(
                label: 'Username',
                placeholder: 'username',
                controller: _usernameController,
                compactLabel: hasError,
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: AppSpacing.gap),
              SpoonFeedTextField(
                label: 'Password',
                placeholder: '••••••••',
                controller: _passwordController,
                obscureText: _obscurePassword,
                onSubmitted: (_) => _submit(),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.textSecondary,
                    size: AppDimensions.icon,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
