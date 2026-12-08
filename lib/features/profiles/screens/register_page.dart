import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/spoonfed_theme.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';

/// Multi-step account registration screen ported from Django's
/// `profiles/views.py` (`register_view`) and `templates/profiles/register.html`:
/// - Step 1: Account credentials (`username`, `email`, `password`, `password2`)
/// - Step 2: Dietary preferences (`diet` & `allergies` chips)
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final Set<String> _selectedDiets = {};
  final Set<String> _selectedAllergies = {};

  int _step = 1;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  /// Validates Step 1 locally (mirroring Django's `SignupForm`) before
  /// advancing to dietary preferences.
  void _continueToStep2() {
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmPasswordController.text;

    if (username.isEmpty) {
      setState(() => _errorMessage = 'Username is required.');
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _errorMessage = 'Enter a valid email address.');
      return;
    }
    if (password.length < 8) {
      setState(
        () => _errorMessage = 'Password must be at least 8 characters long.',
      );
      return;
    }
    if (password != confirm) {
      setState(() => _errorMessage = 'Passwords do not match.');
      return;
    }

    setState(() {
      _errorMessage = null;
      _step = 2;
    });
  }

  Future<void> _submitRegistration() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final service = ProfileService(context.read<CookieRequest>());
      await service.register(
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        password2: _confirmPasswordController.text,
        diet: _selectedDiets.toList(),
        allergies: _selectedAllergies.toList(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        // Return to Step 1 if the server rejected credentials/email.
        if (e.message.toLowerCase().contains('username') ||
            e.message.toLowerCase().contains('email') ||
            e.message.toLowerCase().contains('password')) {
          _step = 1;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Could not reach the server. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SpoonFeedSubScreenScaffold(
      onBack: () {
        if (_step == 2) {
          setState(() => _step = 1);
        } else {
          Navigator.of(context).pop(false);
        }
      },
      children: [
        Text(
          _step == 1 ? 'Create account' : 'Your preferences',
          style: SpoonFeedTextStyles.headingSerif,
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceSm),
        Text(
          _step == 1
              ? 'Step 1 of 2 · Account credentials'
              : 'Step 2 of 2 · Diet & allergy preferences (optional)',
          style: SpoonFeedTextStyles.bodySmall,
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        if (_errorMessage != null) ...[
          SpoonFeedDangerNotice(message: _errorMessage!),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
        ],
        if (_step == 1) ...[
          SpoonFeedTextField(
            label: 'Username',
            placeholder: 'Choose a username',
            controller: _usernameController,
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
          SpoonFeedTextField(
            label: 'Email',
            placeholder: 'you@example.com',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
          SpoonFeedTextField(
            label: 'Password',
            placeholder: 'At least 8 characters',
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
          SpoonFeedTextField(
            label: 'Confirm password',
            placeholder: 'Repeat your password',
            controller: _confirmPasswordController,
            obscureText: _obscureConfirm,
            suffixIcon: IconButton(
              icon: Icon(
                _obscureConfirm ? Icons.visibility_off : Icons.visibility,
                color: SpoonFeedColors.textSecondary,
                size: 20,
              ),
              onPressed: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
            ),
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
          SpoonFeedButton(
            label: 'Continue',
            variant: SpoonFeedButtonVariant.primary,
            onPressed: _continueToStep2,
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
          SpoonFeedButton(
            label: 'Cancel',
            variant: SpoonFeedButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ] else ...[
          Text('Diet', style: SpoonFeedTextStyles.inputLabel),
          const SizedBox(height: SpoonFeedMetrics.spaceSm),
          Wrap(
            spacing: SpoonFeedMetrics.spaceSm,
            runSpacing: SpoonFeedMetrics.spaceSm,
            children: UserProfile.defaultDiets.map((choice) {
              final selected = _selectedDiets.contains(choice.value);
              return FilterChip(
                label: Text(choice.label),
                selected: selected,
                selectedColor: SpoonFeedColors.bgBrandSubtle,
                checkmarkColor: SpoonFeedColors.textBrand,
                backgroundColor: SpoonFeedColors.bgSurface,
                side: BorderSide(
                  color: selected
                      ? SpoonFeedColors.borderBrand
                      : SpoonFeedColors.borderDefault,
                ),
                onSelected: (value) {
                  setState(() {
                    if (value) {
                      _selectedDiets.add(choice.value);
                    } else {
                      _selectedDiets.remove(choice.value);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
          Text('Allergies', style: SpoonFeedTextStyles.inputLabel),
          const SizedBox(height: SpoonFeedMetrics.spaceSm),
          Wrap(
            spacing: SpoonFeedMetrics.spaceSm,
            runSpacing: SpoonFeedMetrics.spaceSm,
            children: UserProfile.defaultAllergies.map((choice) {
              final selected = _selectedAllergies.contains(choice.value);
              return FilterChip(
                label: Text(choice.label),
                selected: selected,
                selectedColor: SpoonFeedColors.bgBrandSubtle,
                checkmarkColor: SpoonFeedColors.textBrand,
                backgroundColor: SpoonFeedColors.bgSurface,
                side: BorderSide(
                  color: selected
                      ? SpoonFeedColors.borderBrand
                      : SpoonFeedColors.borderDefault,
                ),
                onSelected: (value) {
                  setState(() {
                    if (value) {
                      _selectedAllergies.add(choice.value);
                    } else {
                      _selectedAllergies.remove(choice.value);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceXl),
          SpoonFeedButton(
            label: 'Create account',
            variant: SpoonFeedButtonVariant.primary,
            isLoading: _isSubmitting,
            onPressed: _submitRegistration,
          ),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
          SpoonFeedButton(
            label: 'Back',
            variant: SpoonFeedButtonVariant.secondary,
            onPressed: () => setState(() => _step = 1),
          ),
        ],
      ],
    );
  }
}
