import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:spoonfed_mobile/core/theme/spoonfed_theme.dart';
import 'package:spoonfed_mobile/features/profiles/models/history_item.dart';
import 'package:spoonfed_mobile/features/profiles/models/saved_item.dart';
import 'package:spoonfed_mobile/features/profiles/models/user_profile.dart';
import 'package:spoonfed_mobile/features/profiles/screens/change_password_page.dart';
import 'package:spoonfed_mobile/features/profiles/screens/delete_account_page.dart';
import 'package:spoonfed_mobile/features/profiles/screens/edit_account_page.dart';
import 'package:spoonfed_mobile/features/profiles/screens/preferences_page.dart';
import 'package:spoonfed_mobile/features/profiles/screens/profile_page.dart';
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
      theme: buildSpoonFeedTheme(),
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
    testWidgets('MB28 ProfilePage shows Login when logged out', (tester) async {
      final fake = FakeCookieRequest(isLoggedIn: false);
      await tester.pumpWidget(_wrapWithProviders(fake, const ProfilePage()));
      await tester.pumpAndSettle();

      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Log in'), findsOneWidget);
      expect(find.text('Create an account'), findsOneWidget);
    });

    testWidgets('MB28 ProfilePage renders hero card and all actions',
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
      expect(find.text('ACCOUNT'), findsOneWidget);
      expect(find.text('Sasa'), findsOneWidget);
      expect(find.text('Vegetarian · 1,800 kcal daily target'), findsOneWidget);
      expect(find.text('Edit account'), findsOneWidget);
      expect(find.text('Food preferences'), findsOneWidget);
      expect(find.text('Saved collection'), findsOneWidget);
      expect(find.text('Viewing history'), findsOneWidget);
      expect(find.text('Change password'), findsOneWidget);
      expect(find.text('Delete account'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
    });

    testWidgets('MB29 EditAccountPage renders all fields and buttons',
        (tester) async {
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

    testWidgets('MB30 PreferencesPage renders diet, allergies, and calories',
        (tester) async {
      final fake = FakeCookieRequest(isLoggedIn: true);
      final profile = UserProfile.fromJson(_sampleProfileJson());

      await tester.pumpWidget(
        _wrapWithProviders(fake, PreferencesPage(initialProfile: profile)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Food preferences'), findsOneWidget);
      expect(find.text('Diet'), findsOneWidget);
      expect(find.text('Vegetarian'), findsOneWidget);
      expect(find.text('Allergies'), findsOneWidget);
      expect(find.text('None selected'), findsOneWidget);
      expect(find.text('Daily calorie target'), findsOneWidget);
      expect(find.text('Save preferences'), findsOneWidget);
    });

    testWidgets('MB27 SavedCollectionPage loads and displays saved items',
        (tester) async {
      final fake = FakeCookieRequest(
        isLoggedIn: true,
        getResponses: {
          '/api/auth/saved/': {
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
                'metadata': 'Barcode 8991002101234',
              },
            ],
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
    });

    testWidgets('MB31 ViewingHistoryPage renders populated history items',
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
    });

    testWidgets('MB35 ViewingHistoryPage renders empty state', (tester) async {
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

    testWidgets('MB32, MB33, MB34 render all security and confirmation screens',
        (tester) async {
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

      await tester.pumpWidget(
        _wrapWithProviders(fake, const ClearHistoryPage()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Clear viewing history?'), findsOneWidget);
      expect(find.text('Clear history'), findsOneWidget);
    });
  });
}
