import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'core/app_api_config.dart';
import 'core/jwt_utils.dart';
import 'services/token_storage.dart';
import 'ui/login_page.dart';
import 'ui/customer_home_page.dart';
import 'ui/partner_watches_page.dart';
import 'core/partner_role.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppApiConfig.initialize();
  // Log which backend URL the app is using (debug only).
  if (kDebugMode) {
    // ignore: avoid_print
    print('WatchAuth API compile-time default: ${AppApiConfig.compiledDefaultLabel}');
    // ignore: avoid_print
    print('WatchAuth API effective origin: ${AppApiConfig.origin}');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WatchAuth',
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,
      initialRoute: '/',
      onGenerateRoute: (settings) {
        // Premium transitions (fade + slight slide).
        Widget page;
        switch (settings.name) {
          case '/':
            page = const SplashScreen();
            break;
          case '/login':
            page = const LoginPage();
            break;
          case '/customer':
            page = const CustomerHomePage();
            break;
          case '/partner/manufacturer':
            page = const PartnerWatchesPage(role: PartnerRole.manufacturer);
            break;
          case '/partner/distributor':
            page = const PartnerWatchesPage(role: PartnerRole.distributor);
            break;
          case '/partner/retailer':
            page = const PartnerWatchesPage(role: PartnerRole.retailer);
            break;
          default:
            page = const LoginPage();
        }

        return PageRouteBuilder(
          settings: settings,
          transitionDuration: const Duration(milliseconds: 260),
          reverseTransitionDuration: const Duration(milliseconds: 220),
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved =
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
                child: child,
              ),
            );
          },
        );
      },
    );
  }
}

/// Shared helper for splash routing; keeps backend/services unchanged.
Future<String?> resolveInitialRoute() async {
  final token = await TokenStorage().readAccessToken();
  if (token == null || token.trim().isEmpty) return '/login';
  final role = JwtUtils.claimString(token, 'role');
  if (role == null || role.trim().isEmpty) return '/login';
  final upper = role.trim().toUpperCase();
  if (upper == 'CUSTOMER') return '/customer';
  final partnerRole = PartnerRoleX.fromJwt(upper);
  if (partnerRole == null) return '/login';
  return switch (partnerRole) {
    PartnerRole.manufacturer => '/partner/manufacturer',
    PartnerRole.distributor => '/partner/distributor',
    PartnerRole.retailer => '/partner/retailer',
  };
}
