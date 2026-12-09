import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:spoonfed_mobile/core/theme/app_theme.dart';
import 'package:spoonfed_mobile/core/widgets/mobile_chips.dart';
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

/// Minimal fake CookieRequest that serves canned JSON responses without network.
class FakeCookieRequest extends CookieRequest {
  final Map<String, dynamic> getResponses;
  final Map<String, dynamic> postResponses;

  FakeCookieRequest({
    bool isLoggedIn = true,
    this.getResponses = const {},
    this.postResponses = const {},
  }) {
    loggedIn = isLoggedIn;
    initialized = true;
  }

  @override
  Future init() async {
    initialized = true;
  }

  @override
  Future<dynamic> get(String url) async {
    for (final entry in getResponses.entries) {
      if (url.contains(entry.key)) {
        return entry.value;
      }
    }
    return {};
  }

  @override
  Future<dynamic> post(String url, dynamic data) async {
    for (final entry in postResponses.entries) {
      if (url.contains(entry.key)) {
        return entry.value;
      }
    }
    return {'status': true};
  }

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    for (final entry in postResponses.entries) {
      if (url.contains(entry.key)) {
        return entry.value;
      }
    }
    return {'status': true};
  }
}

Map<String, dynamic> _sampleProfileJson() => {
  'username': 'sasa',
  'email': 'sasa@example.com',
  'full_name': 'Sasa',
  'date_of_birth': '2002-04-10',
  'domicile': 'Jakarta',
  'profile_picture': null,
  'diet': ['vegetarian'],
  'allergies': [],
  'calorie_target': 1800,
  'meals_per_day': 3,
  'computed_preferences': {
    'diet': ['vegetarian'],
    'allergies': [],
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

Widget _wrapWithProviders(CookieRequest request, Widget child) {
  return Provider<CookieRequest>.value(
    value: request,
    child: MaterialApp(
      theme: AppTheme.mobile,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Profile models', () {
    test('UserProfile parses JSON and formats hero subtitle', () {
      final profile = UserProfile.fromJson(_sampleProfileJson());
      expect(profile.displayName, 'Sasa');
      expect(profile.dietSummary, 'Vegetarian');
      expect(profile.allergySummary, 'None selected');
      expect(profile.heroSubtitle, 'Vegetarian · 1,800 kcal daily target');
    });

    test('SavedItem parses JSON and formats subtitle', () {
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

  group('Profile Figma screens', () {
    testWidgets('Guest Profile shows auth prompt card when logged out', (
      tester,
    ) async {
      final fake = FakeCookieRequest(isLoggedIn: false);
      await tester.pumpWidget(_wrapWithProviders(fake, const ProfilePage()));
      await tester.pumpAndSettle();

      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Make SpoonFeed yours'), findsOneWidget);
      expect(find.text('Log in'), findsOneWidget);
      expect(find.text('Sign up'), findsOneWidget);
      expect(
        find.textContaining('© 2026 PBP Kelompok 3 KKI'),
        findsOneWidget,
      );
    });

    testWidgets(
      'Authenticated Profile renders identity card, grouped menus, and logout dialog',
      (tester) async {
        final fake = FakeCookieRequest(
          isLoggedIn: true,
          getResponses: {
            '/api/auth/login/': {'authenticated': true, 'username': 'sasa'},
            '/api/auth/profile/': _sampleProfileJson(),
          },
        );

        await tester.pumpWidget(_wrapWithProviders(fake, const ProfilePage()));
        await tester.pumpAndSettle();

        expect(find.text('My profile'), findsOneWidget);
        expect(find.text('Sasa'), findsOneWidget);
        expect(
          find.text('Vegetarian · 1,800 kcal daily target'),
          findsOneWidget,
        );
        expect(find.text('Edit profile'), findsOneWidget);
        expect(find.text('Your collection'), findsOneWidget);
        expect(find.text('View all'), findsOneWidget);
        expect(find.text('Saved products'), findsOneWidget);
        expect(find.text('Saved comparisons'), findsOneWidget);
        expect(find.text('Saved recipes'), findsOneWidget);
        expect(find.text('Saved articles'), findsOneWidget);
        expect(find.text('Viewing history'), findsOneWidget);
        expect(find.text('Preferences & settings'), findsOneWidget);
        expect(find.text('Dietary preferences'), findsOneWidget);
        expect(find.text('Account settings'), findsOneWidget);
        expect(find.text('Log out'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Log out'),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Log out'));
        await tester.pumpAndSettle();

        expect(find.text('Log out of SpoonFeed?'), findsOneWidget);
        expect(find.text('Stay logged in'), findsOneWidget);
      },
    );

    testWidgets('LoginPage renders auth layout and validation feedback', (
      tester,
    ) async {
      final fake = FakeCookieRequest(isLoggedIn: false);
      await tester.pumpWidget(_wrapWithProviders(fake, const LoginPage()));
      await tester.pumpAndSettle();

      expect(find.text('Log in'), findsNWidgets(2));
      expect(find.text('Sign up'), findsOneWidget);
      expect(find.text('Username'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);

      await tester.tap(find.text('Log in').last);
      await tester.pumpAndSettle();

      expect(
        find.text('Please enter both your username and password.'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Browse as guest'), findsOneWidget);
    });

    testWidgets('RegisterPage progresses through all 3 steps to Account created', (
      tester,
    ) async {
      final fake = FakeCookieRequest(
        isLoggedIn: false,
        postResponses: {
          '/api/auth/register/': {'status': true},
        },
      );
      await tester.pumpWidget(_wrapWithProviders(fake, const RegisterPage()));
      await tester.pumpAndSettle();

      expect(find.text('STEP 1 OF 3'), findsOneWidget);
      expect(find.text('Create an account'), findsOneWidget);

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'sasa_user');
      await tester.enterText(fields.at(1), 'sasa@example.com');
      await tester.enterText(fields.at(2), 'password123');
      await tester.enterText(fields.at(3), 'password123');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('STEP 2 OF 3'), findsOneWidget);
      expect(find.text('Make it yours'), findsOneWidget);
      expect(find.text('Halal'), findsOneWidget);
      expect(find.text('Skip for now'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('STEP 3 OF 3'), findsOneWidget);
      expect(find.text("You're all set!"), findsOneWidget);
      expect(find.text('Profile picture (optional)'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(find.text('Account created'), findsOneWidget);
      expect(find.text('Log in with your new account.'), findsOneWidget);
      expect(find.text('Log in'), findsOneWidget);
    });

    testWidgets(
      'AccountSettingsPage renders actions and Delete account confirmation dialog',
      (tester) async {
        final fake = FakeCookieRequest(isLoggedIn: true);
        final profile = UserProfile.fromJson(_sampleProfileJson());

        await tester.pumpWidget(
          _wrapWithProviders(fake, AccountSettingsPage(initialProfile: profile)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Account settings'), findsOneWidget);
        expect(find.text('Edit account'), findsOneWidget);
        expect(find.text('Change password'), findsOneWidget);
        expect(find.text('Delete account'), findsOneWidget);

        await tester.tap(find.text('Delete account'));
        await tester.pumpAndSettle();

        expect(find.text('Delete your account?'), findsOneWidget);
        expect(find.text('Keep account'), findsOneWidget);
      },
    );

    testWidgets('EditAccountPage renders all fields and paired actions', (
      tester,
    ) async {
      final fake = FakeCookieRequest(isLoggedIn: true);
      final profile = UserProfile.fromJson(_sampleProfileJson());

      await tester.pumpWidget(
        _wrapWithProviders(fake, EditAccountPage(initialProfile: profile)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit account'), findsOneWidget);
      expect(find.text('Full name'), findsOneWidget);
      expect(find.text('Date of birth'), findsOneWidget);
      expect(find.text('Domicile'), findsOneWidget);
      expect(find.text('Profile picture'), findsOneWidget);
      expect(find.text('Remove photo'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets(
      'PreferencesViewPage and PreferencesPage render summary and chip editor',
      (tester) async {
        final fake = FakeCookieRequest(isLoggedIn: true);
        final profile = UserProfile.fromJson(_sampleProfileJson());

        await tester.pumpWidget(
          _wrapWithProviders(fake, PreferencesViewPage(initialProfile: profile)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Food preferences'), findsOneWidget);
        expect(find.text('Diet'), findsOneWidget);
        expect(find.text('Vegetarian'), findsOneWidget);
        expect(find.text('Allergies'), findsOneWidget);
        expect(find.text('None selected'), findsOneWidget);
        expect(find.text('Daily calorie target'), findsOneWidget);
        expect(find.text('1,800 kcal'), findsOneWidget);
        expect(find.text('Edit preferences'), findsOneWidget);

        await tester.tap(find.text('Edit preferences'));
        await tester.pumpAndSettle();

        expect(find.byType(SpoonFeedChip), findsWidgets);
        expect(find.text('Save preferences'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);
      },
    );

    testWidgets(
      'SavedCollectionPage displays items, SavedCategoriesPage, and remove dialog',
      (tester) async {
        final fake = FakeCookieRequest(
          isLoggedIn: true,
          getResponses: {
            '/api/auth/saved/?category=all': {
              'category': 'all',
              'count': 2,
              'items': [
                {
                  'id': 1,
                  'item_type': 'comparison',
                  'title': 'My milk comparison',
                  'type': 'Comparison',
                  'metadata': '2 products',
                },
                {
                  'id': 2,
                  'item_type': 'product',
                  'title': 'Ultra Milk Low Fat',
                  'type': 'Product',
                  'metadata': 'Grade C',
                },
              ],
            },
            '/api/auth/saved/?category=comparison': {
              'category': 'comparison',
              'count': 0,
              'items': [],
            },
          },
        );

        await tester.pumpWidget(
          _wrapWithProviders(fake, const SavedCollectionPage()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Saved collection'), findsOneWidget);
        expect(find.text('Filter saved items'), findsOneWidget);
        expect(find.text('My milk comparison'), findsOneWidget);
        expect(find.text('Ultra Milk Low Fat'), findsOneWidget);

        await tester.tap(find.text('Ultra Milk Low Fat'));
        await tester.pumpAndSettle();
        expect(find.text('Remove saved product?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Filter saved items'));
        await tester.pumpAndSettle();
        expect(find.text('Saved categories'), findsOneWidget);
        await tester.tap(find.text('Comparisons'));
        await tester.pumpAndSettle();

        expect(find.text('No saved comparisons'), findsOneWidget);
      },
    );

    testWidgets(
      'ViewingHistoryPage renders populated list and Clear history dialog',
      (tester) async {
        final populatedFake = FakeCookieRequest(
          isLoggedIn: true,
          getResponses: {
            '/api/auth/history/': {
              'count': 1,
              'items': [
                {
                  'id': 5,
                  'barcode': '8991002101234',
                  'product_name': 'Ultra Milk Low Fat',
                  'viewed_at': '2026-12-07T09:30:00Z',
                },
              ],
            },
          },
        );

        await tester.pumpWidget(
          _wrapWithProviders(populatedFake, const ViewingHistoryPage()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Viewing history'), findsOneWidget);
        expect(find.text('Ultra Milk Low Fat'), findsOneWidget);
        expect(find.text('Remove history item'), findsOneWidget);
        expect(find.text('Clear history'), findsOneWidget);

        await tester.tap(find.text('Clear history'));
        await tester.pumpAndSettle();

        expect(find.text('Clear viewing history?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets('ViewingHistoryPage renders empty state', (tester) async {
      final emptyFake = FakeCookieRequest(
        isLoggedIn: true,
        getResponses: {
          '/api/auth/history/': {'count': 0, 'items': []},
        },
      );
      await tester.pumpWidget(
        _wrapWithProviders(emptyFake, const ViewingHistoryPage()),
      );
      await tester.pumpAndSettle();

      expect(find.text('No recently viewed products'), findsOneWidget);
      expect(find.text('Discover products'), findsOneWidget);
    });

    testWidgets('ChangePasswordPage and DeleteAccountPage render properly', (
      tester,
    ) async {
      final fake = FakeCookieRequest(isLoggedIn: true);

      await tester.pumpWidget(
        _wrapWithProviders(fake, const ChangePasswordPage()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Change password'), findsNWidgets(2));
      expect(find.text('Current password'), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithProviders(fake, const DeleteAccountPage()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Delete your account?'), findsOneWidget);
      expect(find.text('Keep account'), findsOneWidget);
    });
  });
}
