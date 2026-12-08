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

String _formatCalories(int value) {
  final str = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    if (i > 0 && (str.length - i) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(str[i]);
  }
  return buffer.toString();
}

/// Summary view of the user's dietary preferences (Figma `Preferences / View`).
class PreferencesViewPage extends StatefulWidget {
  final UserProfile initialProfile;

  const PreferencesViewPage({super.key, required this.initialProfile});

  @override
  State<PreferencesViewPage> createState() => _PreferencesViewPageState();
}

class _PreferencesViewPageState extends State<PreferencesViewPage> {
  late UserProfile _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
  }

  Future<void> _openEditor() async {
    final updated = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(
        builder: (_) => PreferencesPage(initialProfile: _profile),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _profile = updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final calorieText = _profile.calorieTarget != null
        ? '${_formatCalories(_profile.calorieTarget!)} kcal'
        : 'Not set';

    return SpoonFeedProfileTheme(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) Navigator.of(context).pop(_profile);
        },
        child: SpoonFeedSecondaryLayout(
          title: 'Food preferences',
          onBack: () => Navigator.of(context).pop(_profile),
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.margin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SpoonFeedListItem(
                  title: 'Diet',
                  detail: _profile.dietSummary,
                  onTap: _openEditor,
                ),
                const SizedBox(height: AppSpacing.gap),
                SpoonFeedListItem(
                  title: 'Allergies',
                  detail: _profile.allergySummary,
                  onTap: _openEditor,
                ),
                const SizedBox(height: AppSpacing.gap),
                SpoonFeedListItem(
                  title: 'Daily calorie target',
                  detail: calorieText,
                  onTap: _openEditor,
                ),
                const SizedBox(height: AppSpacing.gap),
                SizedBox(
                  width: double.infinity,
                  child: MobileAction('Edit preferences', _openEditor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive editor for diet, allergies, and daily calorie target (Figma `Preferences`).
class PreferencesPage extends StatefulWidget {
  final UserProfile initialProfile;

  const PreferencesPage({super.key, required this.initialProfile});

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
    return SpoonFeedProfileTheme(
      child: SpoonFeedSecondaryLayout(
        title: 'Food preferences',
        action: SpoonFeedActionRow(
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
                children: widget.initialProfile.availableDiets.map((choice) {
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
              Text('Allergies', style: MobileType.control.style()),
              const SizedBox(height: AppSpacing.gap),
              SpoonFeedChipGroup(
                children: widget.initialProfile.availableAllergies.map((choice) {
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
              const SizedBox(height: AppSpacing.gap),
              SpoonFeedTextField(
                label: 'Daily calorie target',
                placeholder: '1800',
                controller: _calorieController,
                keyboardType: TextInputType.number,
                compactLabel: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
