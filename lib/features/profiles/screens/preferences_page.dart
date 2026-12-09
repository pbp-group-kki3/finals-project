import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_actions.dart';
import '../../../core/widgets/mobile_chips.dart';
import '../../../core/widgets/mobile_layouts.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';

class PreferencesPage extends StatefulWidget {
  final UserProfile initialProfile;
  final bool readOnly;

  const PreferencesPage({
    super.key,
    required this.initialProfile,
    this.readOnly = false,
  });

  @override
  State<PreferencesPage> createState() => _PreferencesPageState();
}

class _PreferencesPageState extends State<PreferencesPage> {
  late UserProfile _profile;
  late Set<String> _selectedDiets;
  late Set<String> _selectedAllergies;
  late TextEditingController _calorieController;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
    _selectedDiets = _profile.diet.toSet();
    _selectedAllergies = widget.initialProfile.allergies.toSet();
    _calorieController = TextEditingController(
      text: widget.initialProfile.calorieTarget?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _calorieController.dispose();
    super.dispose();
  }

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(
        builder: (_) => PreferencesPage(initialProfile: _profile),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() {
      _profile = updated;
      _selectedDiets = updated.diet.toSet();
      _selectedAllergies = updated.allergies.toSet();
      _calorieController.text = updated.calorieTarget?.toString() ?? '';
    });
  }

  Future<void> _savePreferences() async {
    final rawCal = _calorieController.text.trim();
    int? parsedCalories;
    if (rawCal.isNotEmpty) {
      parsedCalories = int.tryParse(rawCal);
      if (parsedCalories == null || parsedCalories < 1) {
        setState(
          () => _errorMessage = 'Calorie target must be a positive number.',
        );
        return;
      }
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final service = ProfileService(context.read<CookieRequest>());
      final updated = await service.updatePreferences(
        diet: _selectedDiets.toList(),
        allergies: _selectedAllergies.toList(),
        calorieTarget: parsedCalories,
      );
      if (!mounted) return;
      showSpoonFeedSnackBar(context, 'Preferences updated successfully.');
      Navigator.of(context).pop(updated);
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not save preferences.');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<UserProfile>(
      canPop: !widget.readOnly && !_isSaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && widget.readOnly) Navigator.of(context).pop(_profile);
      },
      child: SpoonFeedProfileTheme(
        child: SpoonFeedSecondaryLayout(
          title: 'Food preferences',
          compact: true,
          onBack: () {
            if (!_isSaving) {
              Navigator.of(context).pop(widget.readOnly ? _profile : null);
            }
          },
          action: widget.readOnly
              ? SizedBox(
                  width: double.infinity,
                  child: MobileAction('Edit preferences', _edit),
                )
              : SpoonFeedActionRow(
                  secondary: MobileAction(
                    'Cancel',
                    _isSaving ? null : () => Navigator.of(context).pop(),
                    style: MobileActionStyle.secondary,
                  ),
                  primary: MobileAction(
                    'Save preferences',
                    _isSaving ? null : _savePreferences,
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
                Text('Diet', style: MobileType.control.style()),
                const SizedBox(height: AppSpacing.gap),
                SpoonFeedChipGroup(
                  runSpacing: 0,
                  children: _profile.availableDiets.map((choice) {
                    final selected = _selectedDiets.contains(choice.value);
                    return SpoonFeedChip(
                      label: choice.label,
                      dense: true,
                      selected: selected,
                      readOnly: widget.readOnly,
                      onPressed: widget.readOnly || _isSaving
                          ? null
                          : () {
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
                Text('Allergies', style: MobileType.control.style()),
                const SizedBox(height: AppSpacing.gap),
                SpoonFeedChipGroup(
                  runSpacing: 0,
                  children: _profile.availableAllergies.map((choice) {
                    final selected = _selectedAllergies.contains(choice.value);
                    return SpoonFeedChip(
                      label: choice.label,
                      dense: true,
                      selected: selected,
                      readOnly: widget.readOnly,
                      onPressed: widget.readOnly || _isSaving
                          ? null
                          : () {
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
                const SizedBox(height: AppSpacing.gap),
                SpoonFeedTextField(
                  label: 'Daily calorie target',
                  placeholder: widget.readOnly ? 'Not set' : '1800',
                  readOnly: widget.readOnly || _isSaving,
                  controller: _calorieController,
                  keyboardType: TextInputType.number,
                  compactLabel: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
