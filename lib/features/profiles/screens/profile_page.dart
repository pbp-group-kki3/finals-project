import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/mobile_tokens.dart';
import '../../../core/theme/mobile_type.dart';
import '../../../core/widgets/mobile_feedback.dart';
import '../../../core/widgets/mobile_navigation.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../widgets/spoonfed_widgets.dart';
import 'account_settings_page.dart';
import 'edit_account_page.dart';
import 'login_page.dart';
import 'preferences_page.dart';
import 'register_page.dart';
import 'saved_collection_page.dart';
import 'viewing_history_page.dart';

class ProfilePage extends StatefulWidget {
  final VoidCallback? onNavigateToDiscover;

  const ProfilePage({super.key, this.onNavigateToDiscover});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isLoading = false;
  bool _isLoggingOut = false;
  UserProfile? _profile;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final request = context.read<CookieRequest>();
    final service = ProfileService(request);
    if (request.initialized &&
        request.loggedIn &&
        service.cachedProfile != null) {
      _profile = service.cachedProfile;
      _loadSessionAndProfile(showSpinner: false, silentAuthFailure: true);
    } else if (request.initialized && !request.loggedIn) {
      _isLoading = false;
      _profile = null;
    } else {
      _loadSessionAndProfile(
        showSpinner: request.initialized && request.loggedIn,
        silentAuthFailure: true,
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final request = context.read<CookieRequest>();
    final service = ProfileService(request);
    if (request.loggedIn && _profile == null && !_isLoading) {
      if (service.cachedProfile != null) {
        _profile = service.cachedProfile;
      }
      _loadSessionAndProfile(
        showSpinner: _profile == null,
        silentAuthFailure: false,
      );
    } else if (!request.loggedIn && _profile != null) {
      _profile = null;
    }
  }

  Future<void> _loadSessionAndProfile({
    bool showSpinner = true,
    bool silentAuthFailure = false,
  }) async {
    final request = context.read<CookieRequest>();
    final service = ProfileService(request);

    final hasSession = await service.checkSession();
    if (!hasSession) {
      if (!mounted) return;
      setState(() {
        _profile = null;
        _errorMessage = null;
        _isLoading = false;
      });
      return;
    }

    if (showSpinner && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final profile = await service.fetchProfile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _errorMessage = null;
        _isLoading = false;
      });
    } on ProfileApiException catch (e) {
      if (e.sessionExpired) {
        request.loggedIn = false;
      }
      if (!mounted) return;
      setState(() {
        if (e.sessionExpired) {
          _profile = null;
        }
        _errorMessage = silentAuthFailure && e.sessionExpired ? null : e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Could not connect to Django. Make sure the server is running.';
        _isLoading = false;
      });
    }
  }

  void _goToDiscover() {
    if (widget.onNavigateToDiscover != null) {
      widget.onNavigateToDiscover!();
      return;
    }

    SpoonFeedFloatingNavBar? navBar = context
        .findAncestorWidgetOfExactType<SpoonFeedFloatingNavBar>();

    if (navBar == null) {
      Element? shellElement;
      context.visitAncestorElements((ancestor) {
        if (ancestor.widget is Scaffold ||
            ancestor.widget.runtimeType.toString() == 'AppShell') {
          shellElement = ancestor;
          return false;
        }
        return true;
      });

      void findNavBar(Element element) {
        if (navBar != null) return;
        if (element.widget is SpoonFeedFloatingNavBar) {
          navBar = element.widget as SpoonFeedFloatingNavBar;
          return;
        }
        element.visitChildren(findNavBar);
      }

      shellElement?.visitChildren(findNavBar);
    }

    navBar?.onSelected(PrimaryDestination.discovery);
  }

  Future<void> _openLogin() async {
    final loggedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const LoginPage(
          subtitle: 'Log in to view your profile, preferences and saved items.',
        ),
      ),
    );
    if (loggedIn == true && mounted) {
      final service = ProfileService(context.read<CookieRequest>());
      if (service.cachedProfile != null) {
        setState(() {
          _profile = service.cachedProfile;
          _errorMessage = null;
        });
      }
      await _loadSessionAndProfile(
        showSpinner: _profile == null,
        silentAuthFailure: false,
      );
    }
  }

  Future<void> _openRegister() async {
    final registered = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const RegisterPage()));
    if (registered == true && mounted) {
      await _openLogin();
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
        builder: (_) => PreferencesPage(initialProfile: profile, readOnly: true),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _profile = updated);
    }
  }

  Future<void> _openAccountSettings(UserProfile profile) async {
    final result = await Navigator.of(context).push<AccountSettingsResult>(
      MaterialPageRoute(
        builder: (_) => AccountSettingsPage(initialProfile: profile),
      ),
    );
    if (!mounted || result == null) return;
    if (result.accountDeleted) {
      setState(() {
        _profile = null;
        _errorMessage = null;
      });
    } else if (result.updatedProfile != null) {
      setState(() => _profile = result.updatedProfile);
    }
  }

  Future<void> _openSavedCollection({String initialCategory = 'all'}) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SavedCollectionPage(
          initialCategory: initialCategory,
          onDiscoverProducts: _goToDiscover,
        ),
      ),
    );
  }

  Future<void> _openViewingHistory() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ViewingHistoryPage(onDiscoverProducts: _goToDiscover),
      ),
    );
  }

  Future<void> _confirmAndLogout() async {
    final confirmed = await showSpoonFeedConfirmDialog(
      context,
      title: 'Log out of SpoonFeed?',
      description: 'Your saved collection will be here when you log in again.',
      cancelLabel: 'Stay logged in',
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

  Widget _buildIdentityCard(UserProfile profile) {
    final pictureUrl = ProfileService.resolveMediaUrl(
      profile.profilePictureUrl,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.section),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: AppColors.brandLight,
            backgroundImage: pictureUrl != null
                ? NetworkImage(pictureUrl)
                : null,
            child: pictureUrl == null
                ? Text(
                    profile.initial,
                    style: MobileType.editorialDisplay.style(
                      AppColors.textPrimary,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: AppSpacing.inset),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(profile.displayName, style: MobileType.title.style()),
                const SizedBox(height: AppSpacing.micro),
                Text(
                  profile.heroSubtitle,
                  style: MobileType.secondary.style(AppColors.textMuted),
                ),
                const SizedBox(height: AppSpacing.micro),
                // InkWell needs a Material ancestor to paint its splash.
                Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: () => _openEditAccount(profile),
                    borderRadius: BorderRadius.circular(AppRadius.cell),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.edit_outlined,
                            size: 14,
                            color: AppColors.textBrand,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Edit profile',
                            style: MobileType.control.style(
                              AppColors.textBrand,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuestView(double gutter) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(gutter, 20, gutter, 116),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Profile', style: MobileType.page.style()),
          const SizedBox(height: AppSpacing.inset),
          if (_errorMessage != null) ...[
            SpoonFeedDangerNotice(message: _errorMessage!),
            const SizedBox(height: AppSpacing.inset),
          ],
          SpoonFeedAuthenticationRequired(
            icon: AppIcons.profile,
            heading: 'Make SpoonFeed yours',
            description:
                'Log in to save your favorites, manage your preferences, and keep track of your healthier choices.',
            onLogin: _openLogin,
            onSignUp: _openRegister,
          ),
          const SizedBox(height: AppSpacing.inset),
          const SpoonFeedFooter(),
        ],
      ),
    );
  }

  Widget _buildAuthenticatedView(UserProfile profile, double gutter) {
    return RefreshIndicator(
      onRefresh: () => _loadSessionAndProfile(silentAuthFailure: false),
      color: AppColors.brand,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(gutter, AppSpacing.section, gutter, 116),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('My profile', style: MobileType.page.style()),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppSpacing.gap),
              SpoonFeedDangerNotice(message: _errorMessage!),
            ],
            const SizedBox(height: AppSpacing.gap),
            _buildIdentityCard(profile),
            const SizedBox(height: AppSpacing.gap),
            SizedBox(
              height: AppDimensions.touch,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Your collection',
                      style: MobileType.metadataStrong.style(
                        AppColors.textBrand,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        _openSavedCollection(initialCategory: 'all'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textBrand,
                      minimumSize: const Size(0, AppDimensions.touch),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.gap,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: MobileType.control.style(AppColors.textBrand),
                    ),
                    child: const Text('View all'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.gap),
            SpoonFeedGroupedMenuCard(
              entries: [
                SpoonFeedMenuEntry(
                  icon: AppIcons.bookmark,
                  label: 'Saved products',
                  onTap: () => _openSavedCollection(initialCategory: 'product'),
                ),
                SpoonFeedMenuEntry(
                  icon: Icons.bar_chart_rounded,
                  label: 'Saved comparisons',
                  onTap: () =>
                      _openSavedCollection(initialCategory: 'comparison'),
                ),
                SpoonFeedMenuEntry(
                  icon: Icons.restaurant_menu,
                  label: 'Saved recipes',
                  onTap: () => _openSavedCollection(initialCategory: 'meal'),
                ),
                SpoonFeedMenuEntry(
                  icon: Icons.article_outlined,
                  label: 'Saved articles',
                  onTap: () => _openSavedCollection(initialCategory: 'article'),
                ),
                SpoonFeedMenuEntry(
                  icon: AppIcons.history,
                  label: 'Viewing history',
                  onTap: _openViewingHistory,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.gap),
            SizedBox(
              height: 24,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  'Preferences & settings',
                  style: MobileType.metadataStrong.style(AppColors.textBrand),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.gap),
            SpoonFeedGroupedMenuCard(
              entries: [
                SpoonFeedMenuEntry(
                  icon: AppIcons.filter,
                  label: 'Dietary preferences',
                  onTap: () => _openPreferences(profile),
                ),
                SpoonFeedMenuEntry(
                  icon: AppIcons.settings,
                  label: 'Account settings',
                  onTap: () => _openAccountSettings(profile),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.gap),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: _isLoggingOut ? null : _confirmAndLogout,
                borderRadius: BorderRadius.circular(AppRadius.control),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppDimensions.touch,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.inset,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          AppIcons.logout,
                          size: AppDimensions.icon,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Log out',
                          style: MobileType.control.style(AppColors.danger),
                        ),
                        if (_isLoggingOut) ...[
                          const SizedBox(width: AppSpacing.gap),
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.danger,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.gap),
            const SpoonFeedFooter(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SpoonFeedProfileTheme(
      child: ColoredBox(
        color: AppColors.bgCanvas,
        child: LayoutBuilder(
          builder: (context, box) {
            final gutter = AppBreakpoint.fromWidth(box.maxWidth).gutter;
            if (_isLoading) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              );
            }
            if (_profile == null) {
              return _buildGuestView(gutter);
            }
            return _buildAuthenticatedView(_profile!, gutter);
          },
        ),
      ),
    );
  }
}
