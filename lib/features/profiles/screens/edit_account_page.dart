import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/mobile_tokens.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';

class EditAccountPage extends StatefulWidget {
  final UserProfile initialProfile;

  const EditAccountPage({super.key, required this.initialProfile});

  @override
  State<EditAccountPage> createState() => _EditAccountPageState();
}

class _EditAccountPageState extends State<EditAccountPage> {
  late UserProfile _profile;
  late TextEditingController _fullNameController;
  late TextEditingController _domicileController;
  late String _dateOfBirth;

  Uint8List? _pickedImageBytes;
  String? _pickedImageName;
  bool _isSaving = false;
  bool _isRemovingPhoto = false;
  String? _errorMessage;

  bool get _hasRemotePhoto =>
      _profile.profilePictureUrl != null &&
      _profile.profilePictureUrl!.trim().isNotEmpty;

  bool get _hasPhoto => _pickedImageBytes != null || _hasRemotePhoto;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
    _fullNameController = TextEditingController(text: _profile.fullName);
    _domicileController = TextEditingController(text: _profile.domicile);
    _dateOfBirth = _profile.dateOfBirth;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _domicileController.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final parsed = DateTime.tryParse(_dateOfBirth);
    final initialDate = (parsed != null && !parsed.isAfter(today))
        ? parsed
        : DateTime(today.year - 20, today.month, today.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: today,
    );

    if (picked != null) {
      final yyyy = picked.year.toString().padLeft(4, '0');
      final mm = picked.month.toString().padLeft(2, '0');
      final dd = picked.day.toString().padLeft(2, '0');
      setState(() => _dateOfBirth = '$yyyy-$mm-$dd');
    }
  }

  Future<void> _pickImage() async {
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
        _pickedImageName = file.name;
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

  Future<void> _removePhoto() async {
    if (_pickedImageBytes != null && !_hasRemotePhoto) {
      setState(() {
        _pickedImageBytes = null;
        _pickedImageName = null;
      });
      return;
    }

    final confirmed = await showSpoonFeedConfirmDialog(
      context,
      title: 'Remove profile picture?',
      description: 'Your profile will use the default avatar.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Remove photo',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _isRemovingPhoto = true;
      _errorMessage = null;
    });

    try {
      final service = ProfileService(context.read<CookieRequest>());
      final updated = await service.removeProfilePicture();
      if (!mounted) return;
      setState(() {
        _profile = updated;
        _pickedImageBytes = null;
        _pickedImageName = null;
      });
      showSpoonFeedSnackBar(context, 'Profile picture removed.');
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not remove profile picture.');
    } finally {
      if (mounted) {
        setState(() => _isRemovingPhoto = false);
      }
    }
  }

  Future<void> _saveChanges() async {
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final service = ProfileService(context.read<CookieRequest>());
      final updated = await service.updateAccount(
        fullName: _fullNameController.text,
        dateOfBirth: _dateOfBirth,
        domicile: _domicileController.text,
        imageBytes: _pickedImageBytes,
        imageFilename: _pickedImageName,
      );
      if (!mounted) return;
      showSpoonFeedSnackBar(context, 'Account information updated.');
      Navigator.of(context).pop(updated);
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Could not save account changes. Please retry.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildAvatarPlaceholder() {
    return Container(
      width: 104,
      height: 104,
      decoration: const BoxDecoration(
        color: Color(0xFFE5E7EB),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: const Icon(Icons.person, size: 52, color: Color(0xFF9CA3AF)),
    );
  }

  Widget _buildProfileAvatar() {
    Widget content;
    if (_pickedImageBytes != null) {
      content = Image.memory(
        _pickedImageBytes!,
        width: 104,
        height: 104,
        fit: BoxFit.cover,
      );
    } else if (_hasRemotePhoto) {
      content = Image.network(
        _profile.profilePictureUrl!,
        width: 104,
        height: 104,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildAvatarPlaceholder(),
      );
    } else {
      content = _buildAvatarPlaceholder();
    }

    return SizedBox(width: 104, height: 104, child: ClipOval(child: content));
  }

  Widget _buildRemoveButton() {
    final enabled = _hasPhoto && !_isRemovingPhoto && !_isSaving;

    return SizedBox(
      width: 152,
      child: OutlinedButton(
        onPressed: enabled ? _removePhoto : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: const Color(0xFFFDF2F2),
          disabledBackgroundColor: const Color(0xFFF9FAFB),
          foregroundColor: const Color(0xFFDC2626),
          disabledForegroundColor: const Color(0xFF9CA3AF),
          side: BorderSide(
            color: enabled ? const Color(0xFFFECACA) : const Color(0xFFE5E7EB),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const Text(
          'Remove',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = _isSaving || _isRemovingPhoto;

    return SpoonFeedProfileTheme(
      child: SpoonFeedSecondaryLayout(
        title: 'Edit account',
        onBack: () => Navigator.of(context).pop(_profile),
        action: SpoonFeedActionRow(
          secondary: MobileAction(
            'Cancel',
            _isSaving ? null : () => Navigator.of(context).pop(_profile),
            style: MobileActionStyle.secondary,
          ),
          primary: MobileAction(
            'Save changes',
            _isSaving ? null : _saveChanges,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.section),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_errorMessage != null) ...[
                SpoonFeedDangerNotice(message: _errorMessage!),
                const SizedBox(height: AppSpacing.gap),
              ],
              Center(
                child: Column(
                  children: [
                    _buildProfileAvatar(),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: 152,
                      child: MobileAction(
                        'Change photo',
                        busy ? null : _pickImage,
                        style: MobileActionStyle.secondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildRemoveButton(),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.section),
              SpoonFeedTextField(
                label: 'Full name',
                placeholder: 'Sasa',
                controller: _fullNameController,
                compactLabel: true,
              ),
              const SizedBox(height: AppSpacing.gap),
              SpoonFeedPickerField(
                label: 'Date of birth',
                valueText: _dateOfBirth.isNotEmpty
                    ? _dateOfBirth
                    : 'Choose a date',
                isPlaceholder: _dateOfBirth.isEmpty,
                onTap: _pickDateOfBirth,
              ),
              const SizedBox(height: AppSpacing.gap),
              SpoonFeedTextField(
                label: 'Domicile',
                placeholder: 'Jakarta',
                controller: _domicileController,
                compactLabel: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
