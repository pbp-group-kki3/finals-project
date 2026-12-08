import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/spoonfed_theme.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';
import 'change_password_page.dart';
import 'delete_account_page.dart';
import 'edit_account_page.dart';
import 'login_page.dart';
import 'preferences_page.dart';
import 'saved_collection_page.dart';
import 'viewing_history_page.dart';

/// MB28 — Profile hub screen (`/profiles/`).
/// Checks the user's `CookieRequest` session:
/// - If logged out: shows `LoginPage` (with registration flow).
/// - If logged in: displays the Figma `My profile` layout with the dark-green
///   `ACCOUNT` hero card, 4 navigation cards (`Edit account`, `Food preferences`,
///   `Saved collection`, `Viewing history`), and 3 action buttons (`Change password`,
///   `Delete account`, `Log out`).
class ProfilePage extends StatefulWidget {
  final VoidCallback? onNavigateToDiscover;

  const ProfilePage({
    super.key,
    this.onNavigateToDiscover,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isLoading = true;
  bool _isLoggingOut = false;
  UserProfile? _profile;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSessionAndProfile();
  }

  /// Verifies the stored session cookie and fetches `UserProfile` if active.
  Future<void> _loadSessionAndProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final request = context.read<CookieRequest>();
    final service = ProfileService(request);

    try {
      final hasSession = await service.checkSession();
      if (!hasSession) {
        if (!mounted) return;
        setState(() {
          _profile = null;
          _isLoading = false;
        });
        return;
      }

      final profile = await service.fetchProfile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _isLoading = false;
      });
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _profile = null;
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _profile = null;
        _errorMessage =
            'Could not connect to Django. Make sure the server is running.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openEditAccount(UserProfile profile) async {
    final updated = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(
        builder: (_) => EditAccountPage(initialProfile: profile),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _profile = updated);
    }
  }

  Future<void> _openPreferences(UserProfile profile) async {
    final updated = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(
        builder: (_) => PreferencesPage(initialProfile: profile),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _profile = updated);
    }
  }

  Future<void> _openSavedCollection() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const SavedCollectionPage()),
    );
  }

  Future<void> _openViewingHistory() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ViewingHistoryPage(
          onDiscoverProducts: widget.onNavigateToDiscover,
        ),
      ),
    );
  }

  Future<void> _openChangePassword() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ChangePasswordPage()),
    );
  }

  Future<void> _openDeleteAccount() async {
    final deleted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const DeleteAccountPage()),
    );
    if (deleted == true && mounted) {
      setState(() {
        _profile = null;
        _errorMessage = null;
      });
    }
  }

  /// MB63 — Confirms and logs out of the active Django session.
  Future<void> _confirmAndLogout() async {
    final confirmed = await showSpoonFeedConfirmDialog(
      context,
      title: 'Log out?',
      description: 'You can log in again whenever you need.',
      confirmLabel: 'Log out',
      isDanger: false,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isLoggingOut = true);
    try {
      final service = ProfileService(context.read<CookieRequest>());
      await service.logout();
      if (!mounted) return;
      setState(() {
        _profile = null;
        _errorMessage = null;
      });
      showSpoonFeedSnackBar(context, 'Logged out successfully.');
    } catch (_) {
      if (!mounted) return;
      showSpoonFeedSnackBar(
        context,
        'Could not log out cleanly. Please retry.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  /// Dark-green `#1F3527` ACCOUNT summary card from Figma MB28.
  Widget _buildAccountHeroCard(UserProfile profile) {
    final pictureUrl = ProfileService.resolveMediaUrl(profile.profilePictureUrl);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SpoonFeedMetrics.spaceXl),
      decoration: BoxDecoration(
        color: SpoonFeedColors.bgFeature,
        borderRadius: BorderRadius.circular(SpoonFeedMetrics.radiusLg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ACCOUNT', style: SpoonFeedTextStyles.overline),
                const SizedBox(height: SpoonFeedMetrics.spaceSm),
                Text(
                  profile.displayName,
                  style: SpoonFeedTextStyles.headingSerifOnFeature,
                ),
                const SizedBox(height: SpoonFeedMetrics.spaceSm),
                Text(
                  profile.heroSubtitle,
                  style: SpoonFeedTextStyles.bodySmall.copyWith(
                    color: SpoonFeedColors.textOnFeatureMuted,
                  ),
                ),
              ],
            ),
          ),
          if (pictureUrl != null) ...[
            const SizedBox(width: SpoonFeedMetrics.spaceMd),
            CircleAvatar(
              radius: 28,
              backgroundColor: SpoonFeedColors.bgBrandSubtle,
              backgroundImage: NetworkImage(pictureUrl),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_profile == null) {
      return Column(
        children: [
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SpoonFeedMetrics.spaceXl,
                SpoonFeedMetrics.spaceLg,
                SpoonFeedMetrics.spaceXl,
                0,
              ),
              child: SpoonFeedDangerNotice(message: _errorMessage!),
            ),
          Expanded(
            child: LoginPage(onLoginSuccess: _loadSessionAndProfile),
          ),
        ],
      );
    }

    final profile = _profile!;
    return RefreshIndicator(
      onRefresh: _loadSessionAndProfile,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(SpoonFeedMetrics.spaceXl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('My profile', style: SpoonFeedTextStyles.headingSerif),
            const SizedBox(height: SpoonFeedMetrics.spaceLg),
            _buildAccountHeroCard(profile),
            const SizedBox(height: SpoonFeedMetrics.spaceLg),
            SpoonFeedListItem(
              title: 'Edit account',
              detail: 'Photo, full name, birth date and domicile',
              onTap: () => _openEditAccount(profile),
            ),
            const SizedBox(height: SpoonFeedMetrics.spaceLg),
            SpoonFeedListItem(
              title: 'Food preferences',
              detail: 'Diet, allergies and calorie target',
              onTap: () => _openPreferences(profile),
            ),
            const SizedBox(height: SpoonFeedMetrics.spaceLg),
            SpoonFeedListItem(
              title: 'Saved collection',
              detail: 'Products, recipes, plans, articles and comparisons',
              onTap: _openSavedCollection,
            ),
            const SizedBox(height: SpoonFeedMetrics.spaceLg),
            SpoonFeedListItem(
              title: 'Viewing history',
              detail: 'Products you recently opened',
              onTap: _openViewingHistory,
            ),
            const SizedBox(height: SpoonFeedMetrics.spaceLg),
            SpoonFeedButton(
              label: 'Change password',
              variant: SpoonFeedButtonVariant.secondary,
              onPressed: _openChangePassword,
            ),
            const SizedBox(height: SpoonFeedMetrics.spaceLg),
            SpoonFeedButton(
              label: 'Delete account',
              variant: SpoonFeedButtonVariant.secondary,
              onPressed: _openDeleteAccount,
            ),
            const SizedBox(height: SpoonFeedMetrics.spaceLg),
            SpoonFeedButton(
              label: 'Log out',
              variant: SpoonFeedButtonVariant.secondary,
              isLoading: _isLoggingOut,
              onPressed: _confirmAndLogout,
            ),
          ],
        ),
      ),
    );
  }
}
