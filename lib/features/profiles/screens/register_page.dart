import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_chips.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';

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
  bool _accountCreated = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  Uint8List? _pickedImageBytes;
  String? _pickedImageName;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _continueToStep2() {
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmPasswordController.text;

    if (username.isEmpty) {
      setState(() => _errorMessage = 'Username is required.');
      return;
    }
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(username)) {
      setState(
        () =>
            _errorMessage = 'Username may only contain letters, numbers and _.',
      );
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

  void _skipPreferences() {
    setState(() {
      _selectedDiets.clear();
      _selectedAllergies.clear();
      _errorMessage = null;
      _step = 3;
    });
  }

  Future<void> _pickImage() async {
    if (_isSubmitting) return;
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedImageBytes = bytes;
        _pickedImageName = file.name.isNotEmpty ? file.name : 'avatar.jpg';
        _errorMessage = null;
      });
    } catch (_) {
      if (!mounted) return;
      showSpoonFeedSnackBar(
        context,
        'Unable to open image picker on this device.',
        isError: true,
      );
    }
  }

  void _clearImage() {
    if (_isSubmitting) return;
    setState(() {
      _pickedImageBytes = null;
      _pickedImageName = null;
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
        profilePictureBytes: _pickedImageBytes,
        profilePictureFilename: _pickedImageName,
      );
      if (!mounted) return;
      setState(() => _accountCreated = true);
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        final lower = e.message.toLowerCase();
        if (lower.contains('username') ||
            lower.contains('email') ||
            lower.contains('password')) {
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

  void _handleBack() {
    if (_isSubmitting) return;
    if (_accountCreated) {
      Navigator.of(context).pop(true);
      return;
    }
    if (_step > 1) {
      setState(() {
        _errorMessage = null;
        _step -= 1;
      });
    } else {
      Navigator.of(context).pop(false);
    }
  }

  Widget _buildBottomBar() {
    if (_accountCreated) {
      return SpoonFeedWorkflowActions(
        primary: MobileAction('Log in', () => Navigator.of(context).pop(true)),
      );
    }

    switch (_step) {
      case 1:
        return SpoonFeedStackedActions(
          primary: MobileAction('Continue', _continueToStep2),
          secondary: MobileAction(
            'Log in',
            () => Navigator.of(context).pop(false),
            style: MobileActionStyle.secondary,
          ),
        );
      case 2:
        return SpoonFeedWorkflowActions(
          secondary: MobileAction(
            'Skip for now',
            _skipPreferences,
            style: MobileActionStyle.secondary,
          ),
          primary: MobileAction(
            'Continue',
            () => setState(() {
              _errorMessage = null;
              _step = 3;
            }),
          ),
        );
      default:
        return SpoonFeedWorkflowActions(
          primary: MobileAction(
            _isSubmitting ? 'Creating account...' : 'Create account',
            _isSubmitting ? null : _submitRegistration,
          ),
        );
    }
  }

  Widget _buildStepBody() {
    if (_accountCreated) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Account created', style: MobileType.editorialHeading.style()),
          const SizedBox(height: AppSpacing.gap),
          Text(
            'Log in with your new account.',
            style: MobileType.body.style(AppColors.textSecondary),
          ),
        ],
      );
    }

    if (_step == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SpoonFeedStepProgress(currentStep: 1),
          const SizedBox(height: AppSpacing.gap),
          Text('Create an account', style: MobileType.editorialHeading.style()),
          const SizedBox(height: AppSpacing.gap),
          if (_errorMessage != null) ...[
            SpoonFeedDangerNotice(message: _errorMessage!),
            const SizedBox(height: AppSpacing.gap),
          ],
          SpoonFeedTextField(
            label: 'Username',
            placeholder: 'username',
            controller: _usernameController,
            helperText: 'Letters, numbers and _ only',
          ),
          const SizedBox(height: AppSpacing.gap),
          SpoonFeedTextField(
            label: 'Email',
            placeholder: 'name@example.com',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: AppSpacing.gap),
          SpoonFeedTextField(
            label: 'Password',
            placeholder: '••••••••',
            controller: _passwordController,
            obscureText: _obscurePassword,
            helperText: 'At least 8 characters',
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
          const SizedBox(height: AppSpacing.gap),
          SpoonFeedTextField(
            label: 'Confirm password',
            placeholder: '••••••••',
            controller: _confirmPasswordController,
            obscureText: _obscureConfirm,
            suffixIcon: IconButton(
              tooltip: _obscureConfirm ? 'Show password' : 'Hide password',
              icon: Icon(
                _obscureConfirm
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: AppColors.textSecondary,
                size: AppDimensions.icon,
              ),
              onPressed: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
            ),
          ),
        ],
      );
    }

    if (_step == 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SpoonFeedStepProgress(currentStep: 2),
          const SizedBox(height: AppSpacing.gap),
          Text('Make it yours', style: MobileType.editorialHeading.style()),
          const SizedBox(height: AppSpacing.gap),
          Text('Diet and allergies', style: MobileType.control.style()),
          const SizedBox(height: AppSpacing.micro),
          Text(
            'Optional. Used to flag products and filter meal plans. You can change this later in your profile.',
            style: MobileType.metadata.style(AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.gap),
          Text('Diet', style: MobileType.metadata.style(AppColors.textMuted)),
          const SizedBox(height: AppSpacing.gap),
          SpoonFeedChipGroup(
            children: UserProfile.defaultDiets.map((choice) {
              final selected = _selectedDiets.contains(choice.value);
              return SpoonFeedChip(
                label: choice.label,
                dense: true,
                selected: selected,
                onPressed: () {
                  setState(() {
                    if (selected) {
                      _selectedDiets.remove(choice.value);
                    } else {
                      _selectedDiets.add(choice.value);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.gap),
          Text(
            'Allergies',
            style: MobileType.metadata.style(AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.gap),
          SpoonFeedChipGroup(
            children: UserProfile.defaultAllergies.map((choice) {
              final selected = _selectedAllergies.contains(choice.value);
              return SpoonFeedChip(
                label: choice.label,
                dense: true,
                selected: selected,
                onPressed: () {
                  setState(() {
                    if (selected) {
                      _selectedAllergies.remove(choice.value);
                    } else {
                      _selectedAllergies.add(choice.value);
                    }
                  });
                },
              );
            }).toList(),
          ),
        ],
      );
    }

    final hasPhoto = _pickedImageBytes != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SpoonFeedStepProgress(currentStep: 3),
        const SizedBox(height: AppSpacing.gap),
        Text("You're all set!", style: MobileType.editorialHeading.style()),
        const SizedBox(height: AppSpacing.gap),
        Text(
          'Add a photo or finish creating your account.',
          style: MobileType.body.style(AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.gap),
        if (_errorMessage != null) ...[
          SpoonFeedDangerNotice(message: _errorMessage!),
          const SizedBox(height: AppSpacing.gap),
        ],
        Center(
          child: CircleAvatar(
            radius: 38,
            backgroundColor: AppColors.brandLight,
            backgroundImage: hasPhoto ? MemoryImage(_pickedImageBytes!) : null,
            child: hasPhoto
                ? null
                : const Icon(Icons.person, size: 42, color: AppColors.brand),
          ),
        ),
        const SizedBox(height: AppSpacing.gap),
        if (hasPhoto) ...[
          Center(
            child: TextButton(
              onPressed: _isSubmitting ? null : _clearImage,
              child: Text(
                'Remove image',
                style: MobileType.metadata.style(AppColors.textSecondary),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.gap),
        ],
        SpoonFeedPickerField(
          label: 'Profile picture (optional)',
          valueText: hasPhoto ? 'Change selected image' : 'Choose an image',
          isPlaceholder: true,
          leadingIcon: Icons.file_upload_outlined,
          centerLabel: hasPhoto,
          onTap: _pickImage,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SpoonFeedProfileTheme(
      child: Scaffold(
        backgroundColor: AppColors.bgCanvas,
        bottomNavigationBar: _buildBottomBar(),
        body: SpoonFeedAuthLayout(
          supportingText: 'Healthy & Sustainable\nLiving, Made Easy.',
          onBack: _handleBack,
          child: _buildStepBody(),
        ),
      ),
    );
  }
}
