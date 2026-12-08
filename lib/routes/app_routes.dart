import 'package:flutter/material.dart';

import '../screens/auth/auth_gate.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/listing/listing_detail_screen.dart';
import '../screens/listing/listing_form_screen.dart';

/// Named routes of the app. Screens navigate with
/// Navigator.pushNamed(context, AppRoutes.xxx, arguments: ...).
///
/// The root route is the AuthGate: it shows the Login screen when nobody is
/// signed in and the main tabs otherwise, so after logout there is no
/// protected screen left to go back to.
class AppRoutes {
  AppRoutes._();

  static const String root = '/';
  static const String signUp = '/signup';
  static const String listingDetail = '/listing';
  static const String editListing = '/listing/edit';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case signUp:
        return _page(const SignUpScreen(), settings);
      case listingDetail:
        return _page(
          ListingDetailScreen(listingId: settings.arguments as String),
          settings,
        );
      case editListing:
        return _page(
          ListingFormScreen(listingId: settings.arguments as String),
          settings,
        );
      default:
        return _page(const AuthGate(), settings);
    }
  }

  static MaterialPageRoute<dynamic> _page(Widget child, RouteSettings s) =>
      MaterialPageRoute(builder: (_) => child, settings: s);
}
