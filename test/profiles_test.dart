import 'package:flutter/material.dart';
import 'package:spoonfed_mobile/features/comparison/controllers/comparison_controller.dart';
import 'comparison/fixture_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:spoonfed_mobile/core/theme/app_theme.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_actions.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_chips.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_feedback.dart';
import 'package:spoonfed_mobile/features/main/providers/discover_provider.dart';
import 'package:spoonfed_mobile/features/main/screens/product_detail_page.dart';
import 'package:spoonfed_mobile/features/main/services/product_service.dart';
import 'package:spoonfed_mobile/features/profiles/models/history_item.dart';
import 'package:spoonfed_mobile/features/profiles/models/saved_item.dart';
import 'package:spoonfed_mobile/features/profiles/models/user_profile.dart';
import 'package:spoonfed_mobile/features/profiles/screens/account_settings_page.dart';
import 'package:spoonfed_mobile/features/profiles/screens/change_password_page.dart';
import 'package:spoonfed_mobile/features/profiles/screens/delete_account_page.dart';
import 'package:spoonfed_mobile/features/profiles/screens/edit_account_page.dart';
import 'package:spoonfed_mobile/features/profiles/screens/login_page.dart';
import 'package:spoonfed_mobile/features/profiles/screens/preferences_page.dart';
import 'package:spoonfed_mobile/features/profiles/screens/profile_page.dart';
import 'package:spoonfed_mobile/features/profiles/screens/register_page.dart';
import 'package:spoonfed_mobile/features/profiles/screens/saved_collection_page.dart';
import 'package:spoonfed_mobile/features/profiles/screens/viewing_history_page.dart';
import 'package:spoonfed_mobile/features/profiles/services/profile_service.dart';
import 'package:spoonfed_mobile/features/profiles/widgets/spoonfed_widgets.dart';

class FakeCookieRequest extends CookieRequest {
  final Map<String, dynamic> getOverrides;
  final Map<String, dynamic> postOverrides;
  final Set<String> throwOnUrls;
  final bool defaultAuthenticated;

  FakeCookieRequest({
    bool isLoggedIn = true,
    this.defaultAuthenticated = true,
    this.getOverrides = const {},
    this.postOverrides = const {},
    this.throwOnUrls = const {},
  }) {
    loggedIn = isLoggedIn;
    initialized = true;
  }

  @override
  Future init() async {
    initialized = true;
  }

  dynamic _matchOverride(String url, Map<String, dynamic> overrides) {
    for (final entry in overrides.entries) {
      if (url.contains(entry.key)) {
        final val = entry.value;
        if (val is Exception) throw val;
        return val;
      }
    }
    return null;
  }

  void _checkThrow(String url) {
    for (final bad in throwOnUrls) {
      if (url.contains(bad)) {
        throw Exception('Simulated network error on $url');
      }
    }
  }

  @override
  Future<dynamic> get(String url) async {
    _checkThrow(url);
    final override = _matchOverride(url, getOverrides);
    if (override != null) return override;

    if (url.contains('session') ||
        url.contains('status') ||
        url.contains('login')) {
      return {
        'authenticated': loggedIn && defaultAuthenticated,
        'status': loggedIn && defaultAuthenticated,
        'username': 'sasa',
      };
    }
    if (url.contains('saved')) {
      return {'category': 'all', 'count': 0, 'items': []};
    }
    if (url.contains('history')) {
      return {'count': 0, 'items': []};
    }
    if (url.contains('profile')) {
      return _sampleProfileJson();
    }
    return {'status': true};
  }

  @override
  Future<dynamic> post(String url, dynamic data) async {
    _checkThrow(url);
    final override = _matchOverride(url, postOverrides);
    if (override != null) return override;

    if (url.contains('login')) {
      loggedIn = true;
      return {
        'status': true,
        'username': 'sasa',
        'profile': _sampleProfileJson(),
      };
    }
    if (url.contains('logout')) {
      loggedIn = false;
      return {'status': true};
    }
    if (url.contains('profile') ||
        url.contains('preferences') ||
        url.contains('picture')) {
      return {'status': true, 'profile': _sampleProfileJson()};
    }
    return {'status': true};
  }

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    return post(url, data);
  }

  @override
  Future<dynamic> login(String url, dynamic data) async {
    return post(url, data);
  }

  @override
  Future<dynamic> logout(String url) async {
    return post(url, {});
  }
}

class _HistoryRequest extends FakeCookieRequest {
  _HistoryRequest()
    : super(
        getOverrides: {
          '/api/auth/history/': {
            'items': [
              {'id': 7, 'barcode': '00123', 'product_name': 'History milk'},
              {'id': 9, 'barcode': '00456', 'product_name': 'Other milk'},
            ],
          },
          '/api/products/00123/': {
            'barcode': '00123',
            'name': 'Fresh detail name',
          },
        },
      );

  final gets = <String>[];
  final posts = <String>[];

  @override
  Future<dynamic> get(String url) {
    gets.add(Uri.parse(url).path);
    return super.get(url);
  }

  @override
  Future<dynamic> post(String url, dynamic data) {
    posts.add(Uri.parse(url).path);
    return super.post(url, data);
  }
}

Map<String, dynamic> _sampleProfileJson({
  String fullName = 'Sasa',
  String? profilePicture,
  int? calorieTarget = 1800,
  List<String> diet = const ['vegetarian'],
  List<String> allergies = const [],
}) => {
  'username': 'sasa',
  'email': 'sasa@example.com',
  'full_name': fullName,
  'date_of_birth': '2002-04-10',
  'domicile': 'Jakarta',
  'profile_picture': profilePicture,
  'diet': diet,
  'allergies': allergies,
  'calorie_target': calorieTarget,
  'meals_per_day': 3,
  'computed_preferences': {
    'diet': diet,
    'allergies': allergies,
    'off_tags': [],
    'spoonacular_intolerances': [],
    'exclude_ingredients': '',
  },
  'available_diets': [
    {'value': 'halal', 'label': 'Halal'},
    {'value': 'vegetarian', 'label': 'Vegetarian'},
    {'value': 'vegan', 'label': 'Vegan'},
    {'value': 'pescatarian', 'label': 'Pescatarian'},
  ],
  'available_allergies': [
    {'value': 'Milk', 'label': 'Milk'},
    {'value': 'Peanuts', 'label': 'Peanuts'},
  ],
};

Future<void> _pumpPushedPage(
  WidgetTester tester,
  CookieRequest request,
  Widget child, {
  DiscoverProvider? discoverProvider,
}) async {
  Widget app = Provider<CookieRequest>.value(
    value: request,
    child: MaterialApp(
      theme: AppTheme.mobile,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => child));
              },
              child: const Text('__launch__'),
            ),
          ),
        ),
      ),
    ),
  );
  if (discoverProvider != null) {
    app = ChangeNotifierProvider<DiscoverProvider>.value(
      value: discoverProvider,
      child: app,
    );
  }
  await tester.pumpWidget(app);
  await tester.tap(find.text('__launch__'));
  await tester.pumpAndSettle();
}

// Profile pages use their own Back control, so pop the route directly.
Future<void> _popPage(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator).last).pop();
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Profile models', () {
    test('UserProfile parses JSON, defaults, and formats summaries', () {
      final profile = UserProfile.fromJson(_sampleProfileJson());
      expect(profile.displayName, 'Sasa');
      expect(profile.initial, 'S');
      expect(profile.dietSummary, 'Vegetarian');
      expect(profile.allergySummary, 'None selected');
      expect(profile.heroSubtitle, 'Vegetarian · 1,800 kcal daily target');

      final fallbackProfile = UserProfile.fromJson(
        _sampleProfileJson(
          fullName: '',
          calorieTarget: null,
          diet: [],
          allergies: ['Milk', 'Peanuts'],
        ),
      );
      expect(fallbackProfile.displayName, 'sasa');
      expect(fallbackProfile.allergySummary, 'Milk, Peanuts');
      expect(fallbackProfile.dietSummary, 'None selected');
    });

    test('Older profile responses preselect normalized diet and allergies', () {
      final profile = UserProfile.fromJson({
        ..._sampleProfileJson(),
        'diet': 'halal',
        'allergies': 'Milk, Peanuts',
        'computed_preferences': {
          'diet': ['halal'],
          'allergies': ['Milk', 'Peanuts'],
        },
      });
      expect(profile.diet, ['halal']);
      expect(profile.allergies, ['Milk', 'Peanuts']);
    });

    test('SavedItem parses JSON and formats subtitle & categories', () {
      final item = SavedItem.fromJson({
        'id': 4,
        'item_type': 'comparison',
        'title': 'My milk comparison',
        'type': 'Comparison',
        'metadata': '2 products',
        'created_at': '2026-12-01T10:00:00Z',
      });
      expect(item.id, 4);
      expect(item.itemType, 'comparison');
      expect(item.subtitle, 'Comparison · 2 products');

      expect(SavedCategory.labelFor('product'), isNotEmpty);
      expect(SavedCategory.labelFor('comparison'), isNotEmpty);
      expect(SavedCategory.labelFor('article'), isNotEmpty);
      expect(SavedCategory.labelFor('meal'), isNotEmpty);
      expect(SavedCategory.labelFor('unknown'), isNotEmpty);
    });

    test('HistoryItem parses JSON cleanly', () {
      final item = HistoryItem.fromJson({
        'id': 9,
        'barcode': '8991002101234',
        'product_name': 'Ultra Milk Low Fat',
        'viewed_at': '2026-12-07T09:30:00Z',
      });
      expect(item.id, 9);
      expect(item.productName, 'Ultra Milk Low Fat');
      expect(item.subtitle, contains('8991002101234'));
    });
  });

  group('ProfileService', () {
    test(
      'resolveMediaUrl handles null, empty, absolute, and relative paths',
      () {
        expect(ProfileService.resolveMediaUrl(null), isNull);
        expect(ProfileService.resolveMediaUrl(''), isNull);
        expect(ProfileService.resolveMediaUrl('   '), isNull);
        expect(
          ProfileService.resolveMediaUrl('https://example.com/pic.png'),
          'https://example.com/pic.png',
        );
        expect(
          ProfileService.resolveMediaUrl('http://example.com/pic.png'),
          'http://example.com/pic.png',
        );
        expect(
          ProfileService.resolveMediaUrl('/media/avatars/a.png'),
          contains('/media/avatars/a.png'),
        );
        expect(
          ProfileService.resolveMediaUrl('media/avatars/b.png'),
          contains('media/avatars/b.png'),
        );
      },
    );

    test(
      'checkSession, fetchProfile, login, register, and logout work',
      () async {
        final fake = FakeCookieRequest(
          isLoggedIn: true,
          getOverrides: {'profile': _sampleProfileJson()},
        );
        final service = ProfileService(fake);

        expect(await service.checkSession(), isTrue);

        final profile = await service.fetchProfile();
        expect(profile.username, 'sasa');
        expect(service.cachedProfile?.username, 'sasa');

        await service.register(
          username: 'sasa2',
          email: 'sasa2@example.com',
          password: 'password123',
          password2: 'password123',
          diet: ['halal'],
          allergies: ['Milk'],
        );

        await service.login(username: 'sasa', password: 'password123');
        expect(fake.loggedIn, isTrue);

        await service.logout();
        expect(fake.loggedIn, isFalse);
        expect(await service.checkSession(), isFalse);
      },
    );

    test('checkSession reads the local session without a request', () async {
      final brokenFake = FakeCookieRequest(
        isLoggedIn: false,
        throwOnUrls: {'session', 'status', 'login'},
      );
      final service = ProfileService(brokenFake);
      expect(await service.checkSession(), isFalse);
    });

    test(
      'account, picture, preferences, password, and delete operations succeed',
      () async {
        final fake = FakeCookieRequest(
          isLoggedIn: true,
          postOverrides: {
            'profile': {
              'status': true,
              // Account details and preferences share the profile endpoint.
              'profile': _sampleProfileJson(
                fullName: 'New Name',
                calorieTarget: 2200,
              ),
            },
            'picture': {
              'status': true,
              'profile': _sampleProfileJson(profilePicture: null),
            },
            'preferences': {
              'status': true,
              'profile': _sampleProfileJson(calorieTarget: 2200),
            },
            'password': {'status': true},
            'delete': {'status': true},
          },
        );
        final service = ProfileService(fake);

        final updated = await service.updateAccount(
          fullName: 'New Name',
          dateOfBirth: '2002-04-10',
          domicile: 'Jakarta',
        );
        expect(updated.fullName, 'New Name');

        final removedPic = await service.removeProfilePicture();
        expect(removedPic.profilePictureUrl, isNull);

        final updatedPrefs = await service.updatePreferences(
          diet: ['vegan'],
          allergies: ['Milk'],
          calorieTarget: 2200,
        );
        expect(updatedPrefs.calorieTarget, 2200);

        await service.changePassword(
          currentPassword: 'old',
          newPassword: 'newpassword',
          confirmPassword: 'newpassword',
        );

        await service.deleteAccount();
      },
    );

    test('saved items & history service methods execute cleanly', () async {
      final fake = FakeCookieRequest(
        isLoggedIn: true,
        getOverrides: {
          'saved': {
            'items': [
              {
                'id': 1,
                'item_type': 'product',
                'title': 'Oat Milk',
                'type': 'Product',
                'metadata': 'Grade A',
              },
            ],
          },
          'history': {
            'items': [
              {
                'id': 10,
                'barcode': '123456',
                'product_name': 'Oat Milk',
                'viewed_at': '2026-12-08T08:00:00Z',
              },
            ],
          },
        },
      );
      final service = ProfileService(fake);

      final saved = await service.fetchSavedItems(category: 'product');
      expect(saved.length, 1);
      await service.removeSavedItem(itemType: 'product', id: 1);

      final history = await service.fetchHistory();
      expect(history.length, 1);
      await service.removeHistoryItem(10);
      await service.clearHistory();
    });

    test('throws ProfileApiException across API error formats', () async {
      final fake = FakeCookieRequest(
        isLoggedIn: true,
        getOverrides: {
          'profile': {'status': false, 'message': 'Unauthorized'},
          'saved': {'status': false, 'message': 'Saved error'},
          'history': {'status': false, 'message': 'History error'},
        },
        postOverrides: {
          'login': {'status': false, 'message': 'Bad credentials'},
          'register': {
            'status': false,
            'errors': {
              'username': ['Already exists'],
            },
          },
          'profile': {'status': false, 'message': 'Invalid birth date'},
          'picture': {'status': false, 'message': 'No picture'},
          'preferences': {'status': false, 'message': 'Invalid calories'},
          'password': {'status': false, 'error': 'Wrong old password'},
          'delete': {'status': false, 'message': 'Cannot delete'},
          'saved': {'status': false, 'message': 'Remove failed'},
          'history': {'status': false, 'message': 'History update failed'},
        },
      );
      final service = ProfileService(fake);

      expect(service.fetchProfile(), throwsA(isA<ProfileApiException>()));
      expect(service.fetchSavedItems(), throwsA(isA<ProfileApiException>()));
      expect(service.fetchHistory(), throwsA(isA<ProfileApiException>()));
      expect(
        service.login(username: 'a', password: 'b'),
        throwsA(isA<ProfileApiException>()),
      );
      expect(
        service.register(
          username: 'a',
          email: 'a@b.com',
          password: 'password123',
          password2: 'password123',
        ),
        throwsA(isA<ProfileApiException>()),
      );
      expect(
        service.updateAccount(
          fullName: 'A',
          dateOfBirth: '2099-01-01',
          domicile: 'B',
        ),
        throwsA(isA<ProfileApiException>()),
      );
      expect(
        service.removeProfilePicture(),
        throwsA(isA<ProfileApiException>()),
      );
      expect(
        service.updatePreferences(diet: [], allergies: [], calorieTarget: -1),
        throwsA(isA<ProfileApiException>()),
      );
      expect(
        service.changePassword(
          currentPassword: 'x',
          newPassword: 'y',
          confirmPassword: 'y',
        ),
        throwsA(isA<ProfileApiException>()),
      );
      expect(service.deleteAccount(), throwsA(isA<ProfileApiException>()));
      expect(
        service.removeSavedItem(itemType: 'product', id: 1),
        throwsA(isA<ProfileApiException>()),
      );
      expect(service.removeHistoryItem(1), throwsA(isA<ProfileApiException>()));
      expect(service.clearHistory(), throwsA(isA<ProfileApiException>()));
    });
  });

  group('SpoonFeed shared widgets', () {
    testWidgets(
      'renders notices, buttons, lists, pickers, dialogs, and snackbars',
      (tester) async {
        bool? dialogResult;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.mobile,
            home: SpoonFeedProfileTheme(
              child: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SpoonFeedDangerNotice(message: 'Error occurred'),
                      SpoonFeedDangerSubtleButton(
                        label: 'Danger enabled',
                        onPressed: () {},
                      ),
                      const SpoonFeedDangerSubtleButton(
                        label: 'Danger disabled',
                        onPressed: null,
                      ),
                      SpoonFeedEmptyState(
                        heading: 'Nothing here',
                        description: 'Try adding something.',
                      ),
                      const SpoonFeedStepProgress(currentStep: 1),
                      const SpoonFeedStepProgress(currentStep: 3),
                      SpoonFeedListItem(
                        title: 'Static item',
                        detail: 'No tap handler',
                      ),
                      SpoonFeedPickerField(
                        label: 'Picker',
                        valueText: 'Selected value',
                        isPlaceholder: false,
                        centerLabel: true,
                        leadingIcon: Icons.calendar_today,
                        onTap: () {},
                      ),
                      SpoonFeedWorkflowActions(
                        primary: MobileAction('Single action', () {}),
                      ),
                      const SpoonFeedFooter(),
                      Builder(
                        builder: (ctx) => Column(
                          children: [
                            ElevatedButton(
                              onPressed: () async {
                                dialogResult = await showSpoonFeedConfirmDialog(
                                  ctx,
                                  title: 'Confirm action?',
                                  description: 'Are you sure?',
                                  cancelLabel: 'No',
                                  confirmLabel: 'Yes',
                                  isDanger: false,
                                );
                              },
                              child: const Text('Open Dialog'),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                showSpoonFeedSnackBar(
                                  ctx,
                                  'Saved!',
                                  isError: false,
                                );
                                showSpoonFeedSnackBar(
                                  ctx,
                                  'Failed!',
                                  isError: true,
                                );
                              },
                              child: const Text('Show Snackbars'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Error occurred'), findsOneWidget);
        expect(find.text('Danger enabled'), findsOneWidget);
        expect(find.text('Danger disabled'), findsOneWidget);
        expect(find.text('Nothing here'), findsOneWidget);
        expect(find.text('STEP 1 OF 3'), findsOneWidget);
        expect(find.text('STEP 3 OF 3'), findsOneWidget);
        expect(find.text('Static item'), findsOneWidget);
        expect(find.text('Selected value'), findsOneWidget);

        await tester.ensureVisible(find.text('Open Dialog'));
        await tester.tap(find.text('Open Dialog'));
        await tester.pumpAndSettle();
        expect(find.text('Confirm action?'), findsOneWidget);
        await tester.tap(find.text('Yes'));
        await tester.pumpAndSettle();
        expect(dialogResult, isTrue);

        await tester.ensureVisible(find.text('Show Snackbars'));
        await tester.tap(find.text('Show Snackbars'));
        await tester.pumpAndSettle();
        expect(find.text('Failed!'), findsOneWidget);
      },
    );
  });

  group('ProfilePage', () {
    testWidgets(
      'Guest view shows auth prompt and navigates to Login & Register',
      (tester) async {
        final fake = FakeCookieRequest(isLoggedIn: false);
        await _pumpPushedPage(tester, fake, const ProfilePage());

        expect(find.text('Make SpoonFeed yours'), findsOneWidget);

        await tester.tap(find.text('Log in'));
        await tester.pumpAndSettle();
        expect(
          find.text('Healthy & Sustainable\nLiving, Made Easy.'),
          findsOneWidget,
        );

        await _popPage(tester);

        await tester.tap(find.text('Sign up'));
        await tester.pumpAndSettle();
        expect(find.text('Create an account'), findsOneWidget);
      },
    );

    testWidgets('Authenticated view opens sub-pages, refreshes, and logs out', (
      tester,
    ) async {
      final fake = FakeCookieRequest(
        isLoggedIn: true,
        getOverrides: {'profile': _sampleProfileJson()},
      );

      await _pumpPushedPage(tester, fake, const ProfilePage());

      expect(find.text('My profile'), findsOneWidget);
      expect(find.text('Sasa'), findsOneWidget);

      await tester.fling(find.text('My profile'), const Offset(0, 300), 1000);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      expect(find.text('Edit account'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('View all'));
      await tester.pumpAndSettle();
      expect(find.text('Saved collection'), findsOneWidget);
      await _popPage(tester);

      await tester.tap(find.text('Saved products'));
      await tester.pumpAndSettle();
      expect(find.text('No saved products'), findsOneWidget);
      await _popPage(tester);

      await tester.tap(find.text('Viewing history'));
      await tester.pumpAndSettle();
      expect(find.text('No recently viewed products'), findsOneWidget);
      await _popPage(tester);

      await tester.scrollUntilVisible(
        find.text('Dietary preferences'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Dietary preferences'));
      await tester.pumpAndSettle();
      expect(find.text('Food preferences'), findsOneWidget);
      await _popPage(tester);

      await tester.tap(find.text('Account settings'));
      await tester.pumpAndSettle();
      expect(find.text('Account settings'), findsOneWidget);
      await _popPage(tester);

      await tester.scrollUntilVisible(
        find.text('Log out'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out').last);
      await tester.pumpAndSettle();

      expect(find.text('Make SpoonFeed yours'), findsOneWidget);
    });

    testWidgets(
      'A failed profile refresh keeps the current session signed in',
      (tester) async {
        final fake = FakeCookieRequest(
          isLoggedIn: true,
          getOverrides: {
            'profile': {'detail': 'Profile temporarily unavailable.'},
          },
        );
        await _pumpPushedPage(tester, fake, const ProfilePage());
        expect(fake.loggedIn, isTrue);
        expect(find.text('Profile temporarily unavailable.'), findsOneWidget);
      },
    );

    testWidgets('Handles server error when fetching profile', (tester) async {
      final fake = FakeCookieRequest(
        isLoggedIn: true,
        throwOnUrls: {'profile'},
      );

      await _pumpPushedPage(tester, fake, const ProfilePage());

      expect(
        find.text(
          'Could not connect to Django. Make sure the server is running.',
        ),
        findsOneWidget,
      );
    });
  });

  group('LoginPage', () {
    testWidgets(
      'Validates empty inputs, toggles password visibility, and submits',
      (tester) async {
        var loginCalled = false;
        final fake = FakeCookieRequest(isLoggedIn: false);

        await _pumpPushedPage(
          tester,
          fake,
          LoginPage(onLoginSuccess: () => loginCalled = true),
        );

        await tester.tap(find.text('Log in').last);
        await tester.pumpAndSettle();
        expect(
          find.text('Please enter both your username and password.'),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('Show password'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Hide password'), findsOneWidget);

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'sasa');
        await tester.enterText(fields.at(1), 'secret123');
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();

        expect(loginCalled, isTrue);
        expect(find.text('Welcome back, sasa!'), findsOneWidget);
      },
    );

    testWidgets('Displays error notice on failed login request', (
      tester,
    ) async {
      final fake = FakeCookieRequest(
        isLoggedIn: false,
        postOverrides: {
          'login': {'status': false, 'message': 'Invalid credentials.'},
        },
      );

      await _pumpPushedPage(tester, fake, const LoginPage());

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'sasa');
      await tester.enterText(fields.at(1), 'wrongpass');
      await tester.tap(find.text('Log in').last);
      await tester.pumpAndSettle();

      expect(find.text('Invalid credentials.'), findsOneWidget);
      expect(find.text('Browse as guest'), findsOneWidget);
    });
  });

  group('RegisterPage', () {
    testWidgets(
      'Validates step 1 fields, supports skip preferences & completion',
      (tester) async {
        final fake = FakeCookieRequest(
          isLoggedIn: false,
          postOverrides: {
            'register': {'status': true},
          },
        );
        await _pumpPushedPage(tester, fake, const RegisterPage());

        final fields = find.byType(TextField);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Username is required.'), findsOneWidget);

        await tester.enterText(fields.at(0), 'bad user!');
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(
          find.text('Username may only contain letters, numbers and _.'),
          findsOneWidget,
        );

        await tester.enterText(fields.at(0), 'valid_user');
        await tester.enterText(fields.at(1), 'not-an-email');
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Enter a valid email address.'), findsOneWidget);

        await tester.enterText(fields.at(1), 'valid@example.com');
        await tester.enterText(fields.at(2), 'short');
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(
          find.text('Password must be at least 8 characters long.'),
          findsOneWidget,
        );

        await tester.enterText(fields.at(2), 'password123');
        await tester.enterText(fields.at(3), 'different123');
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Passwords do not match.'), findsOneWidget);

        await tester.enterText(fields.at(3), 'password123');
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('STEP 2 OF 3'), findsOneWidget);

        await tester.tap(find.text('Halal'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Halal'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Skip for now'));
        await tester.pumpAndSettle();
        expect(find.text('STEP 3 OF 3'), findsOneWidget);

        await tester.tap(find.text('Choose an image'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Create account'));
        await tester.pumpAndSettle();

        expect(find.text('Account created'), findsOneWidget);
        await tester.tap(find.text('Log in'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'Bounces back to step 1 when server returns username/email error',
      (tester) async {
        final fake = FakeCookieRequest(
          isLoggedIn: false,
          postOverrides: {
            'register': {
              'status': false,
              'message': 'Username is already taken.',
            },
          },
        );
        await _pumpPushedPage(tester, fake, const RegisterPage());

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'taken_user');
        await tester.enterText(fields.at(1), 'taken@example.com');
        await tester.enterText(fields.at(2), 'password123');
        await tester.enterText(fields.at(3), 'password123');
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Create account'));
        await tester.pumpAndSettle();

        expect(find.text('STEP 1 OF 3'), findsOneWidget);
        expect(find.text('Username is already taken.'), findsOneWidget);
      },
    );
  });

  group(
    'AccountSettingsPage, EditAccountPage, ChangePasswordPage, DeleteAccountPage',
    () {
      testWidgets(
        'EditAccountPage picks date, removes picture, and saves changes',
        (tester) async {
          final updatedJson = _sampleProfileJson(fullName: 'Sasa Updated');
          final fake = FakeCookieRequest(
            isLoggedIn: true,
            postOverrides: {
              'picture': {
                'status': true,
                'profile': _sampleProfileJson(profilePicture: null),
              },
              'profile': {'status': true, 'profile': updatedJson},
            },
          );
          final profile = UserProfile.fromJson(
            _sampleProfileJson(profilePicture: '/media/avatar.png'),
          );

          await _pumpPushedPage(
            tester,
            fake,
            EditAccountPage(initialProfile: profile),
          );

          await tester.tap(find.text('2002-04-10'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('OK'));
          await tester.pumpAndSettle();

          await tester.ensureVisible(find.text('Change photo'));
          await tester.tap(find.text('Change photo'));
          await tester.pumpAndSettle();

          await tester.ensureVisible(find.text('Remove'));
          await tester.tap(find.text('Remove'));
          await tester.pumpAndSettle();
          expect(find.text('Remove profile picture?'), findsOneWidget);
          await tester.tap(find.text('Remove photo').last);
          await tester.pumpAndSettle();
          expect(find.text('Profile picture removed.'), findsOneWidget);
          // Let the floating snackbar leave so it doesn't cover Save.
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle();

          final fields = find.byType(TextField);
          await tester.enterText(fields.at(0), 'Sasa Updated');
          await tester.enterText(fields.at(1), 'Bandung');
          await tester.tap(find.text('Save changes'));
          await tester.pumpAndSettle();

          expect(find.text('Account information updated.'), findsOneWidget);
        },
      );

      testWidgets(
        'ChangePasswordPage validates, toggles visibility, and submits',
        (tester) async {
          final fake = FakeCookieRequest(
            isLoggedIn: true,
            postOverrides: {
              'password': {'status': true},
            },
          );

          await _pumpPushedPage(tester, fake, const ChangePasswordPage());

          await tester.tap(find.byTooltip('Show password').first);
          await tester.pumpAndSettle();

          await tester.tap(find.text('Change password').last);
          await tester.pumpAndSettle();
          expect(
            find.text('Please fill in all password fields.'),
            findsOneWidget,
          );

          final fields = find.byType(TextField);
          await tester.enterText(fields.at(0), 'oldpass123');
          await tester.enterText(fields.at(1), 'newpass123');
          await tester.enterText(fields.at(2), 'mismatch123');
          await tester.tap(find.text('Change password').last);
          await tester.pumpAndSettle();
          expect(find.text('New passwords do not match.'), findsOneWidget);

          await tester.enterText(fields.at(2), 'newpass123');
          await tester.tap(find.text('Change password').last);
          await tester.pumpAndSettle();
          expect(find.text('Password changed successfully.'), findsOneWidget);
        },
      );

      testWidgets('DeleteAccountPage deletes account and handles error', (
        tester,
      ) async {
        final successFake = FakeCookieRequest(
          isLoggedIn: true,
          postOverrides: {
            'delete': {'status': true},
          },
        );

        await _pumpPushedPage(tester, successFake, const DeleteAccountPage());

        await tester.tap(find.text('Delete account'));
        await tester.pumpAndSettle();
        expect(find.text('Your account has been deleted.'), findsOneWidget);

        final errorFake = FakeCookieRequest(
          isLoggedIn: true,
          throwOnUrls: {'delete'},
        );
        // Start from a fresh tree so the success snackbar can't cover the button.
        await tester.pumpWidget(const SizedBox());
        await _pumpPushedPage(tester, errorFake, const DeleteAccountPage());

        await tester.tap(find.text('Delete account'));
        await tester.pumpAndSettle();
        expect(find.text('Could not delete account.'), findsOneWidget);
      });

      testWidgets('AccountSettingsPage executes delete account flow', (
        tester,
      ) async {
        final fake = FakeCookieRequest(
          isLoggedIn: true,
          postOverrides: {
            'delete': {'status': true},
          },
        );
        final profile = UserProfile.fromJson(_sampleProfileJson());

        await _pumpPushedPage(
          tester,
          fake,
          AccountSettingsPage(initialProfile: profile),
        );

        await tester.tap(find.text('Delete account'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete account').last);
        await tester.pumpAndSettle();

        expect(find.text('Your account has been deleted.'), findsOneWidget);
      });
    },
  );

  group('PreferencesPage', () {
    testWidgets(
      'Toggles chips, validates calorie input, and saves preferences',
      (tester) async {
        final updatedJson = _sampleProfileJson(
          diet: ['vegetarian', 'vegan'],
          allergies: ['Milk'],
          calorieTarget: 2100,
        );
        final fake = FakeCookieRequest(
          isLoggedIn: true,
          postOverrides: {
            // Preferences are saved through the profile endpoint.
            'profile': {'status': true, 'profile': updatedJson},
          },
        );
        final profile = UserProfile.fromJson(_sampleProfileJson());

        await _pumpPushedPage(
          tester,
          fake,
          PreferencesPage(initialProfile: profile, readOnly: true),
        );

        expect(
          tester.widget<TextField>(find.byType(TextField)).readOnly,
          isTrue,
        );
        expect(
          tester
              .widget<SpoonFeedChip>(
                find.widgetWithText(SpoonFeedChip, 'Vegan'),
              )
              .onPressed,
          isNull,
        );
        final originalPage = tester.element(find.byType(PreferencesPage));
        await tester.tap(find.text('Edit preferences'));
        await tester.pumpAndSettle();
        expect(tester.element(find.byType(PreferencesPage)), same(originalPage));
        await tester.enterText(find.byType(TextField), '999');
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          profile.calorieTarget?.toString() ?? '',
        );
        await tester.tap(find.text('Edit preferences'));
        await tester.pumpAndSettle();

        expect(find.byType(SpoonFeedChip), findsWidgets);
        await tester.tap(find.text('Vegan'));
        await tester.tap(find.text('Milk'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), '-50');
        await tester.tap(find.text('Save preferences'));
        await tester.pumpAndSettle();
        expect(
          find.text('Calorie target must be a positive number.'),
          findsOneWidget,
        );

        await tester.enterText(find.byType(TextField), '2100');
        await tester.tap(find.text('Save preferences'));
        await tester.pumpAndSettle();

        expect(find.text('Preferences updated successfully.'), findsOneWidget);
        expect(tester.element(find.byType(PreferencesPage)), same(originalPage));
        expect(find.text('Edit preferences'), findsOneWidget);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          '2100',
        );
      },
    );
  });

  group('SavedCollectionPage & ViewingHistoryPage', () {
    testWidgets(
      'SavedCollectionPage removes items, handles meals, and triggers Discover',
      (tester) async {
        var discoverTriggered = false;
        final fake = FakeCookieRequest(
          isLoggedIn: true,
          getOverrides: {
            'category=all': {
              'category': 'all',
              'count': 2,
              'items': [
                {
                  'id': 2,
                  'item_type': 'product',
                  'title': 'Ultra Milk Low Fat',
                  'type': 'Product',
                  'metadata': 'Grade C',
                },
                {
                  'id': 3,
                  'item_type': 'meal',
                  'title': 'Tofu Stir Fry',
                  'type': 'Meal',
                  'metadata': '450 kcal',
                },
              ],
            },
            'category=article': {
              'category': 'article',
              'count': 0,
              'items': [],
            },
          },
          postOverrides: {
            'saved': {'status': true},
          },
        );

        await _pumpPushedPage(
          tester,
          fake,
          SavedCollectionPage(
            onDiscoverProducts: () => discoverTriggered = true,
          ),
        );

        await tester.tap(find.text('Ultra Milk Low Fat'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove product'));
        await tester.pumpAndSettle();
        expect(find.text('Item removed from Saved.'), findsOneWidget);

        await tester.tap(find.text('Tofu Stir Fry'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove meal'));
        await tester.pumpAndSettle();
        expect(find.text('No saved items yet'), findsOneWidget);

        await tester.tap(find.text('Filter saved items'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Articles'));
        await tester.pumpAndSettle();

        expect(find.text('No saved articles'), findsOneWidget);
        await tester.tap(find.text('Discover products'));
        await tester.pumpAndSettle();
        expect(discoverTriggered, isTrue);
      },
    );

    testWidgets(
      'Saved comparison opens its snapshot and has a separate remove action',
      (tester) async {
        final fake = FakeCookieRequest(
          isLoggedIn: true,
          getOverrides: {
            'category=all': {
              'category': 'all',
              'count': 1,
              'items': [
                {
                  'open_url': '/profiles/saved/comparisons/1/',
                  'item_type': 'comparison',
                  'title': 'My milk comparison',
                  'type': 'Comparison',
                  'metadata': '2 products',
                },
              ],
            },
          },
        );
        final repository = FixtureRepository();
        await repository.save(
          ['ultra', 'diamond'],
          'My milk comparison',
          'Saved notes',
        );
        final controller = ComparisonController(
          repository,
          sessionIdentity: () => 'member',
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          ChangeNotifierProvider<ComparisonController>.value(
            value: controller,
            child: Provider<CookieRequest>.value(
              value: fake,
              child: MaterialApp(
                theme: AppTheme.mobile,
                home: const SavedCollectionPage(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('My milk comparison'));
        await tester.pumpAndSettle();
        expect(find.text('Saved notes'), findsOneWidget);
        expect(find.text('Edit details'), findsOneWidget);
        expect(find.text('Back to Saved'), findsNothing);
        expect(find.byTooltip('Save comparison'), findsNothing);
        expect(find.byTooltip('Saved comparison'), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);

        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Remove My milk comparison'));
        await tester.pumpAndSettle();
        expect(find.text('Remove saved comparison?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('My milk comparison'), findsOneWidget);
      },
    );

    testWidgets('ViewingHistoryPage removes single item and clears history', (
      tester,
    ) async {
      final fake = FakeCookieRequest(
        isLoggedIn: true,
        getOverrides: {
          'history': {
            'count': 2,
            'items': [
              {
                'id': 5,
                'barcode': '8991002101234',
                'product_name': 'Ultra Milk Low Fat',
                'viewed_at': '2026-12-07T09:30:00Z',
              },
              {
                'id': 6,
                'barcode': '8991002105678',
                'product_name': 'Oatside Barista',
                'viewed_at': '2026-12-08T10:30:00Z',
              },
            ],
          },
        },
        postOverrides: {
          'history': {'status': true},
        },
      );

      await _pumpPushedPage(tester, fake, const ViewingHistoryPage());

      await tester.tap(
        find.byTooltip('Remove Ultra Milk Low Fat from history'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ultra Milk Low Fat'), findsNothing);
      expect(find.text('Oatside Barista'), findsOneWidget);

      await tester.ensureVisible(find.text('Clear history'));
      await tester.tap(find.text('Clear history'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear history').last);
      await tester.pumpAndSettle();

      expect(find.text('No recently viewed products'), findsOneWidget);
    });

    testWidgets(
      'history opens by barcode, reloads on back, removes by record ID',
      (tester) async {
        final request = _HistoryRequest();
        final store = DiscoverProvider(ProductService(request));
        addTearDown(store.dispose);

        await _pumpPushedPage(
          tester,
          request,
          const ViewingHistoryPage(),
          discoverProvider: store,
        );

        await tester.tap(find.text('History milk'));
        await tester.pumpAndSettle();
        expect(find.byType(ProductDetailPage), findsOneWidget);
        expect(find.text('Fresh detail name'), findsWidgets);
        expect(request.gets.where((p) => p.startsWith('/api/products/')), [
          '/api/products/00123/',
        ]);
        expect(request.posts, isEmpty);

        final compare = find.text('+ Compare');
        await tester.ensureVisible(compare);
        await tester.tap(compare);
        await tester.pumpAndSettle();
        expect(store.isInCompare('00123'), isTrue);

        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        expect(
          request.gets.where((p) => p == '/api/auth/history/'),
          hasLength(2),
        );

        await tester.tap(find.byTooltip('Remove Other milk from history'));
        await tester.pumpAndSettle();
        expect(request.posts, ['/api/auth/history/9/delete/']);
        expect(find.byType(ViewingHistoryPage), findsOneWidget);
        expect(find.text('History milk'), findsOneWidget);
        expect(find.text('Other milk'), findsNothing);
      },
    );
  });
}
