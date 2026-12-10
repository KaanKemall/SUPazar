// Widget tests that run the real providers and screens with the fake
// services from fakes.dart (no Firebase needed). They check every screen
// on a small and a large phone for overflow errors and test the main
// data flows. Run with: flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supazar/main.dart';
import 'package:supazar/models/category.dart';
import 'package:supazar/providers/settings_provider.dart';

import 'fakes.dart';

const _sizes = {
  'small phone (320x568)': Size(320, 568),
  'large phone (430x932)': Size(430, 932),
};

class _Harness {
  _Harness({bool signedIn = true, bool failLoading = false})
    : auth = FakeAuthService(signedInUid: signedIn ? 'u1' : null),
      users = FakeUserService(),
      listings = FakeListingService(failLoading: failLoading);

  final FakeAuthService auth;
  final FakeUserService users;
  final FakeListingService listings;
}

Future<_Harness> _pumpApp(
  WidgetTester tester, {
  Size size = const Size(400, 860),
  bool signedIn = true,
  bool failLoading = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final h = _Harness(signedIn: signedIn, failLoading: failLoading);
  final settings = SettingsProvider();
  await settings.load();
  await tester.pumpWidget(
    SUPazarApp(
      settings: settings,
      authService: h.auth,
      userService: h.users,
      listingService: h.listings,
    ),
  );
  await tester.pumpAndSettle();
  return h;
}

Future<void> _openTab(WidgetTester t, String tab) async {
  await t.tap(find.text(tab).last);
  await t.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final entry in _sizes.entries) {
    group(entry.key, () {
      final size = entry.value;

      testWidgets('Login and sign up', (t) async {
        await _pumpApp(t, size: size, signedIn: false);
        expect(find.text('Buy & sell on campus'), findsOneWidget);
        await t.ensureVisible(find.text('Sign up'));
        await t.tap(find.text('Sign up'));
        await t.pumpAndSettle();
        expect(find.text('Create your SUPazar account'), findsOneWidget);
      });

      testWidgets('Main tabs, detail and edit', (t) async {
        await _pumpApp(t, size: size);
        expect(find.text('Calculus textbook'), findsOneWidget);
        await t.tap(find.text('Calculus textbook'));
        await t.pumpAndSettle();
        expect(find.text('Contact seller'), findsOneWidget);
        await t.pageBack();
        await t.pumpAndSettle();

        await _openTab(t, 'Post');
        await _openTab(t, 'My Listings');
        await t.tap(find.text('Edit').first);
        await t.pumpAndSettle();
        expect(find.text('Edit listing'), findsOneWidget);
        await t.pageBack();
        await t.pumpAndSettle();
        await _openTab(t, 'Profile');
        expect(find.text('Kaan Kemal Başkan'), findsOneWidget);
      });
    });
  }

  testWidgets('Wrong password shows a clear error', (t) async {
    await _pumpApp(t, signedIn: false);
    await t.enterText(find.byType(TextFormField).at(0), 'kaan@sabanciuniv.edu');
    await t.enterText(find.byType(TextFormField).at(1), 'wrong-pass');
    await t.tap(find.text('Log in'));
    await t.pumpAndSettle();
    expect(find.text('Wrong email or password. Please try again.'), findsOne);
  });

  testWidgets('Login opens Home, logout goes back to Login', (t) async {
    await _pumpApp(t, signedIn: false);
    await t.enterText(find.byType(TextFormField).at(0), 'kaan@sabanciuniv.edu');
    await t.enterText(find.byType(TextFormField).at(1), 'secret1');
    await t.tap(find.text('Log in'));
    await t.pumpAndSettle();
    expect(find.text('Calculus textbook'), findsOneWidget);

    await _openTab(t, 'Profile');
    await t.tap(find.text('Log out').last);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Log out').last);
    await t.pumpAndSettle();
    expect(find.text('Buy & sell on campus'), findsOneWidget);
  });

  testWidgets('Sign up with a used email shows an error', (t) async {
    await _pumpApp(t, signedIn: false);
    await t.tap(find.text('Sign up'));
    await t.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(0), 'Test User');
    await t.enterText(fields.at(1), 'kaan@sabanciuniv.edu');
    await t.enterText(fields.at(3), 'secret1');
    await t.enterText(fields.at(4), 'secret1');
    await t.ensureVisible(find.text('Create account'));
    await t.tap(find.text('Create account'));
    await t.pumpAndSettle();
    expect(find.text('An account already exists with this email.'), findsOne);
  });

  testWidgets('Published listing appears in My Listings and Home', (t) async {
    final h = await _pumpApp(t);
    await _openTab(t, 'Post');

    await t.tap(find.text('Publish'));
    await t.pumpAndSettle();
    expect(find.text('Title is required'), findsOneWidget);

    await t.enterText(find.byType(TextFormField).at(0), 'Physics notes');
    await t.enterText(find.byType(TextFormField).at(2), '80');
    final dropdown = find.byType(DropdownButtonFormField<ListingCategory>);
    await t.ensureVisible(dropdown);
    await t.pumpAndSettle();
    await t.tap(dropdown);
    await t.pumpAndSettle();
    await t.tap(find.text('Books').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Publish'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Publish').last);
    await t.pumpAndSettle();

    expect(find.text('Listing published'), findsOneWidget);
    expect(find.text('Physics notes'), findsOneWidget); // My Listings
    expect(h.listings.listings.any((l) => l.title == 'Physics notes'), isTrue);
    await _openTab(t, 'Home');
    expect(find.text('Physics notes'), findsOneWidget);
  });

  testWidgets('Delete removes the listing from the data source', (t) async {
    final h = await _pumpApp(t);
    await _openTab(t, 'My Listings');
    expect(find.text('Mini fridge'), findsOneWidget);

    await t.tap(find.text('Delete').first);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Delete'));
    await t.pumpAndSettle();
    expect(find.text('Listing deleted'), findsOneWidget);
    expect(find.text('Mini fridge'), findsNothing);
    expect(h.listings.listings.any((l) => l.id == 'l2'), isFalse);
  });

  testWidgets('Loading error shows a message and Try again', (t) async {
    final h = await _pumpApp(t, failLoading: true);
    expect(find.text('Something went wrong'), findsOneWidget);
    h.listings.failLoading = false;
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(find.text('Calculus textbook'), findsOneWidget);
  });

  testWidgets('Category filter is saved with Shared Preferences', (t) async {
    await _pumpApp(t);
    await t.tap(find.text('Books'));
    await t.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('home_category'), 'books');

    final restored = SettingsProvider();
    await restored.load();
    expect(restored.homeCategory, ListingCategory.books);
  });
}
