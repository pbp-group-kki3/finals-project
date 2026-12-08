import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/spoonfed_theme.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';

/// MB30 — Food preferences screen (`/profiles/edit/` preferences section).
/// Allows multi-selecting diets & allergies (MB64 modal sheets) and setting a
/// daily calorie target, matching Django's `PreferencesForm`.
class PreferencesPage extends StatefulWidget {
  final UserProfile initialProfile;

  const PreferencesPage({
    super.key,
    required this.initialProfile,
  });

  @override
  State<PreferencesPage> createState() => _PreferencesPageState();
}

class _PreferencesPageState extends State<PreferencesPage> {
  late Set<String> _selectedDiets;
  late Set<String> _selectedAllergies;
  late TextEditingController _calorieController;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedDiets = widget.initialProfile.diet.toSet();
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

  /// Opens a multi-select modal sheet for Diet or Allergy choices (MB64).
  Future<void> _openMultiSelectSheet({
    required String title,
    required List<PreferenceChoice> choices,
    required Set<String> selectedValues,
    required ValueChanged<Set<String>> onConfirm,
  }) async {
    final draft = Set<String>.from(selectedValues);
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      backgroundColor: SpoonFeedColors.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(SpoonFeedMetrics.radiusLg),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(SpoonFeedMetrics.spaceXl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(title, style: SpoonFeedTextStyles.headingH3),
                    const SizedBox(height: SpoonFeedMetrics.spaceMd),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: choices.map((choice) {
                          final checked = draft.contains(choice.value);
                          return CheckboxListTile(
                            value: checked,
                            activeColor: SpoonFeedColors.bgBrand,
                            title: Text(
                              choice.label,
                              style: SpoonFeedTextStyles.title,
                            ),
                            contentPadding: EdgeInsets.zero,
                            onChanged: (value) {
                              setModalState(() {
                                if (value == true) {
                                  draft.add(choice.value);
                                } else {
                                  draft.remove(choice.value);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: SpoonFeedMetrics.spaceMd),
                    SpoonFeedButton(
                      label: 'Done',
                      variant: SpoonFeedButtonVariant.primary,
                      onPressed: () => Navigator.of(sheetContext).pop(draft),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (result != null) {
      onConfirm(result);
    }
  }

  String get _dietDisplayText {
    if (_selectedDiets.isEmpty) return 'None selected';
    final labels = {
      for (final c in widget.initialProfile.availableDiets) c.value: c.label,
    };
    return _selectedDiets.map((v) => labels[v] ?? v).join(', ');
  }

  String get _allergyDisplayText {
    if (_selectedAllergies.isEmpty) return 'None selected';
    return _selectedAllergies.join(', ');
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
    return SpoonFeedSubScreenScaffold(
      children: [
        Text('Food preferences', style: SpoonFeedTextStyles.headingSerif),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        if (_errorMessage != null) ...[
          SpoonFeedDangerNotice(message: _errorMessage!),
          const SizedBox(height: SpoonFeedMetrics.spaceLg),
        ],
        SpoonFeedPickerField(
          label: 'Diet',
          valueText: _dietDisplayText,
          isPlaceholder: _selectedDiets.isEmpty,
          onTap: () => _openMultiSelectSheet(
            title: 'Select diet preferences',
            choices: widget.initialProfile.availableDiets,
            selectedValues: _selectedDiets,
            onConfirm: (next) => setState(() => _selectedDiets = next),
          ),
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedPickerField(
          label: 'Allergies',
          valueText: _allergyDisplayText,
          isPlaceholder: _selectedAllergies.isEmpty,
          onTap: () => _openMultiSelectSheet(
            title: 'Select allergies',
            choices: widget.initialProfile.availableAllergies,
            selectedValues: _selectedAllergies,
            onConfirm: (next) => setState(() => _selectedAllergies = next),
          ),
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedTextField(
          label: 'Daily calorie target',
          placeholder: '1800',
          controller: _calorieController,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedButton(
          label: 'Save preferences',
          variant: SpoonFeedButtonVariant.primary,
          isLoading: _isSaving,
          onPressed: _savePreferences,
        ),
        const SizedBox(height: SpoonFeedMetrics.spaceLg),
        SpoonFeedButton(
          label: 'Cancel',
          variant: SpoonFeedButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
