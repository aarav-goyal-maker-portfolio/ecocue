// // // lib/app/app.dart


// // import 'package:ecohealth/core/provider/connectivity_provider.dart';
// // import 'package:ecohealth/screens/helper_screens/no_connection_screen.dart';
// // import 'package:flutter/material.dart';
// // import 'package:provider/provider.dart';
// // import 'router.dart';
// // import '../core/theme/app_theme.dart';
// // import '../core/theme/theme_provider.dart';

// // class MyApp extends StatelessWidget {
// //   const MyApp({super.key});

// //   @override
// //   Widget build(BuildContext context) {
// //     return MultiProvider(
// //       providers: [
// //         ChangeNotifierProvider(create: (context) => ThemeProvider()),
// //         ChangeNotifierProvider(create: (context) => ConnectivityProvider()..initialize()),
// //       ],
// //       child: Consumer2<ThemeProvider, ConnectivityProvider>(
// //         builder: (context, themeProvider, connectivityProvider, child) {
// //           // Show loading while checking initial connection
// //           if (!connectivityProvider.hasInitialized) {
// //             return MaterialApp(
// //               home: Scaffold(
// //                 body: Center(
// //                   child: CircularProgressIndicator(
// //                     valueColor: AlwaysStoppedAnimation<Color>(
// //                       themeProvider.isDarkTheme ? Colors.white : Colors.green,
// //                     ),
// //                   ),
// //                 ),
// //               ),
// //             );
// //           }

// //           // Show no connection screen if offline
// //           if (!connectivityProvider.isConnected) {
// //             return MaterialApp(
// //               debugShowCheckedModeBanner: false,
// //               title: 'EcoHealth',
// //               theme: AppTheme.lightTheme,
// //               darkTheme: AppTheme.darkTheme,
// //               themeMode: themeProvider.isDarkTheme ? ThemeMode.dark : ThemeMode.light,
// //               home: NoConnectionScreen(
// //                 onReconnect: () async {
// //                   await connectivityProvider.checkConnection();
// //                 },
// //               ),
// //             );
// //           }

// //           // Normal app with router when connected
// //           return MaterialApp.router(
// //             debugShowCheckedModeBanner: false,
// //             title: 'EcoHealth',
            
// //             // Theme configuration
// //             theme: AppTheme.lightTheme,
// //             darkTheme: AppTheme.darkTheme,
// //             themeMode: themeProvider.isDarkTheme ? ThemeMode.dark : ThemeMode.light,
            
// //             routerConfig: AppRouter.router,
// //           );
// //         },
// //       ),
// //     );
// //   }
// // }

// // lib/app/app.dart
// import 'package:ecohealth/core/provider/connectivity_provider.dart';
// import 'package:ecohealth/screens/helper_screens/no_connection_screen.dart';
// import 'package:ecohealth/services/auth_provider.dart';
// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'router.dart';
// import '../core/theme/app_theme.dart';
// import '../core/theme/theme_provider.dart';

// class MyApp extends StatelessWidget {
//   const MyApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return MultiProvider(
//       providers: [
//         ChangeNotifierProvider(create: (context) => ThemeProvider()),
//         ChangeNotifierProvider(create: (context) => ConnectivityProvider()..initialize()),
//         ChangeNotifierProvider(create: (context) => AuthProvider()),
//       ],
//       child: Consumer3<ThemeProvider, ConnectivityProvider, AuthProvider>(
//         builder: (context, themeProvider, connectivityProvider, authProvider, child) {
//           // Show loading while checking initial connection or auth state
//           if (!connectivityProvider.hasInitialized || authProvider.isLoading) {
//             return MaterialApp(
//               home: Scaffold(
//                 body: Center(
//                   child: CircularProgressIndicator(
//                     valueColor: AlwaysStoppedAnimation<Color>(
//                       themeProvider.isDarkTheme ? Colors.white : Colors.green,
//                     ),
//                   ),
//                 ),
//               ),
//             );
//           }

//           // Show no connection screen if offline
//           if (!connectivityProvider.isConnected) {
//             return MaterialApp(
//               debugShowCheckedModeBanner: false,
//               title: 'EcoHealth',
//               theme: AppTheme.lightTheme,
//               darkTheme: AppTheme.darkTheme,
//               themeMode: themeProvider.isDarkTheme ? ThemeMode.dark : ThemeMode.light,
//               home: NoConnectionScreen(
//                 onReconnect: () async {
//                   await connectivityProvider.checkConnection();
//                 },
//               ),
//             );
//           }

//           // Normal app with router when connected and auth state loaded
//           return MaterialApp.router(
//             debugShowCheckedModeBanner: false,
//             title: 'EcoHealth',
            
//             // Theme configuration
//             theme: AppTheme.lightTheme,
//             darkTheme: AppTheme.darkTheme,
//             themeMode: themeProvider.isDarkTheme ? ThemeMode.dark : ThemeMode.light,
            
//             routerConfig: AppRouter.createRouter(authProvider),
//           );
//         },
//       ),
//     );
//   }
// }

import 'package:ecohealth/core/provider/connectivity_provider.dart';
import 'package:ecohealth/screens/helper_screens/no_connection_screen.dart';
import 'package:ecohealth/services/auth_provider_for_screen.dart';
import 'package:flutter/material.dart';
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
        ChangeNotifierProvider(create: (context) => ConnectivityProvider()..initialize()),
        ChangeNotifierProvider(create: (context) => AuthProvider()),
      ],
      child: Consumer<ConnectivityProvider>(
        builder: (context, connectivityProvider, child) {
          // Show loading while checking initial connection
          if (!connectivityProvider.hasInitialized) {
            return Consumer<ThemeProvider>(
              builder: (context, themeProvider, _) {
                return MaterialApp(
                  home: Scaffold(
                    body: Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          themeProvider.isDarkTheme ? Colors.white : Colors.green,
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          }

          // Show no connection screen if offline
          if (!connectivityProvider.isConnected) {
            return Consumer<ThemeProvider>(
              builder: (context, themeProvider, _) {
                return MaterialApp(
                  debugShowCheckedModeBanner: false,
                  title: 'EcoHealth',
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  themeMode: themeProvider.isDarkTheme ? ThemeMode.dark : ThemeMode.light,
                  home: NoConnectionScreen(
                    onReconnect: () async {
                      await connectivityProvider.checkConnection();
                    },
                  ),
                );
              },
            );
          }

          // Normal app with router - THEME CONSUMER ONLY WRAPS THE MaterialApp.router
          return _AppWithRouter();
        },
      ),
    );
  }
}

// Separate widget for the main app to avoid router recreation
class _AppWithRouter extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Get AuthProvider once - don't recreate router on theme changes
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final router = AppRouter.createRouter(authProvider);
    
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp.router(
          debugShowCheckedModeBanner: false,
          title: 'EcoHealth',
          
          // Theme configuration - only this rebuilds on theme change
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.isDarkTheme ? ThemeMode.dark : ThemeMode.light,
          
          routerConfig: router, // Router stays the same
        );
      },
    );
  }
}