import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/listing_provider.dart';
import 'providers/settings_provider.dart';
import 'routes/app_routes.dart';
import 'services/auth_service.dart';
import 'services/listing_service.dart';
import 'services/user_service.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final settings = SettingsProvider();
  await settings.load();
  runApp(SUPazarApp(settings: settings));
}

/// Creates the shared providers and the MaterialApp.
/// The services can be replaced with fakes in widget tests.
class SUPazarApp extends StatelessWidget {
  const SUPazarApp({
    super.key,
    required this.settings,
    this.authService,
    this.userService,
    this.listingService,
  });

  final SettingsProvider settings;
  final AuthService? authService;
  final UserService? userService;
  final ListingService? listingService;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            authService: authService ?? AuthService(),
            userService: userService,
          ),
        ),
        // ListingProvider follows the signed-in user from AuthProvider.
        ChangeNotifierProxyProvider<AuthProvider, ListingProvider>(
          create: (_) => ListingProvider(service: listingService),
          update: (_, auth, listings) => listings!..setUser(auth.user),
        ),
      ],
      child: MaterialApp(
        title: 'SUPazar',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: AppRoutes.root,
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
  }
}
