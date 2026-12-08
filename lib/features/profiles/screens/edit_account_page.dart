import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/spoonfed_theme.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';

/// MB29 — Edit account screen (`/profiles/edit/`).
/// Mirrors Django's `AccountForm` + `profile_picture_delete` flow:
/// - Full name, Date of birth (`YYYY-MM-DD`, capped at today), Domicile
/// - Profile picture upload via `image_picker`
/// - Remove photo confirmation & deletion (`MB50`)
class EditAccountPage extends StatefulWidget {
  final UserProfile initialProfile;

  const EditAccountPage({
    super.key,
    required this.initialProfile,
  });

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

  /// Opens a calendar picker capped at today, matching Django's future-date rule.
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

  /// Lets the user choose a new profile photo from the device gallery.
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

  /// Confirms (MB50) and removes the stored profile picture on Django.
  Future<void> _removePhoto() async {
    if (_pickedImageBytes != null && _profile.profilePictureUrl == null) {
      setState(() {
        _pickedImageBytes = null;
        _pickedImageName = null;
      });
      return;
    }

    final confirmed = await showSpoonFeedConfirmDialog(
      context,
      title: 'Remove your profile picture?',
      description:
          'Your account and other profile information will stay unchanged.',
      confirmLabel: 'Remove',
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

  Widget _buildAvatarPreview() {
    final resolvedUrl =
        ProfileService.resolveMediaUrl(_profile.profilePictureUrl);
    ImageProvider? imageProvider;
    if (_pickedImageBytes != null) {
      imageProvider = MemoryImage(_pickedImageBytes!);
    } else if (resolvedUrl != null) {
      imageProvider = NetworkImage(resolvedUrl);
    }

    return Row(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: SpoonFeedColors.bgBrandSubtle,
          backgroundImage: imageProvider,
          child: imageProvider == null
              ? Text(
                  _profile.initial,
                  style: SpoonFeedTextStyles.title.copyWith(
                    color: SpoonFeedColors.textBrand,
                    fontSize: 20,
                  ),
                )
              : null,
        ),
        const SizedBox(width: SpoonFeedMetrics.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_profile.username, style: SpoonFeedTextStyles.title),
              Text(_profile.email, style: SpoonFeedTextStyles.bodySmall),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        _pickedImageBytes != null || _profile.profilePictureUrl != null;

    return SpoonFeedSubScreenScaffold(
      onBack: () => Navigator.of(context).pop(_profile),
      children: [
        Text('Edit account', style: SpoonFeedTextStyles.headingSerif),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        _buildAvatarPreview(),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        if (_errorMessage != null) ...[
          SpoonFeedDangerNotice(message: _errorMessage!),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
        ],
        SpoonFeedTextField(
          label: 'Full name',
          placeholder: 'Sasa',
          controller: _fullNameController,
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedPickerField(
          label: 'Date of birth',
          valueText: _dateOfBirth.isNotEmpty ? _dateOfBirth : 'Choose a date',
          isPlaceholder: _dateOfBirth.isEmpty,
          onTap: _pickDateOfBirth,
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedTextField(
          label: 'Domicile',
          placeholder: 'Jakarta',
          controller: _domicileController,
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedPickerField(
          label: 'Profile picture',
          valueText: _pickedImageName ?? 'Choose an image',
          isPlaceholder: _pickedImageName == null,
          onTap: _pickImage,
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedButton(
          label: 'Remove photo',
          variant: SpoonFeedButtonVariant.secondary,
          isLoading: _isRemovingPhoto,
          onPressed: hasPhoto ? _removePhoto : null,
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedButton(
          label: 'Save changes',
          variant: SpoonFeedButtonVariant.primary,
          isLoading: _isSaving,
          onPressed: _saveChanges,
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedButton(
          label: 'Cancel',
          variant: SpoonFeedButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(_profile),
        ),
      ],
    );
  }
}
