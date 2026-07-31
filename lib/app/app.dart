import 'package:ecohealth/constants/globals.dart';
import 'package:ecohealth/core/provider/connectivity_provider.dart';
import 'package:ecohealth/core/provider/eco_points_provider.dart';
import 'package:ecohealth/core/provider/challenge_provider.dart';
import 'package:ecohealth/core/provider/user_profile_provider.dart';
import 'package:ecohealth/core/provider/community_provider.dart';
import 'package:ecohealth/screens/helper_screens/no_connection_screen.dart';
import 'package:ecohealth/services/auth_provider_for_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'router.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_provider.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => ThemeProvider()),
        ChangeNotifierProvider(
          create: (context) => ConnectivityProvider()..initialize(),
        ),
        ChangeNotifierProvider(create: (context) => AuthProvider()),
        ChangeNotifierProvider(
          create: (context) => EcoPointsProvider()..initialize(),
        ),
        ChangeNotifierProvider(
          create: (context) => ChallengeProvider()..initialize(),
        ),
        ChangeNotifierProvider(
          create: (context) => UserProfileProvider()..initialize(),
        ),
        ChangeNotifierProvider(
          create: (context) => CommunityProvider()..initialize(),
        ),
      ],
      // Show the app immediately - splash screen handles all loading
      child: _AppWithRouter(),
    );
  }
}

// Separate widget for the main app to avoid router recreation
class _AppWithRouter extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final connectivityProvider = Provider.of<ConnectivityProvider>(
      context,
      listen: false,
    );
    final router = AppRouter.createRouter(authProvider, connectivityProvider);
    globalRouter = router;

    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp.router(
          debugShowCheckedModeBanner: false,
          title: 'EcoCue',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode:
              themeProvider.useSystemTheme
                  ? ThemeMode.system
                  : (themeProvider.isDarkTheme
                      ? ThemeMode.dark
                      : ThemeMode.light),
          // Respect the user's font-size setting, but keep extreme scales from
          // shattering layouts (D4): scale caps at 1.4x, floors at 0.85x.
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                textScaler: media.textScaler
                    .clamp(minScaleFactor: 0.85, maxScaleFactor: 1.4),
              ),
              child: child!,
            );
          },
          routerConfig: router,
        );
      },
    );
  }
}
