// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'router.dart';
// import '../core/theme/app_theme.dart';
// import '../core/theme/theme_provider.dart';

// class MyApp extends StatelessWidget {
//   const MyApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return ChangeNotifierProvider(
//       create: (context) => ThemeProvider(),
//       child: Consumer<ThemeProvider>(
//         builder: (context, themeProvider, child) {
//           return MaterialApp.router(
//             debugShowCheckedModeBanner: false,
//             title: 'EcoHealth',
            
//             // Theme configuration
//             theme: AppTheme.lightTheme,
//             darkTheme: AppTheme.darkTheme,
//             themeMode: themeProvider.isDarkTheme ? ThemeMode.dark : ThemeMode.light,
            
//             routerConfig: AppRouter.router,
//           );
//         },
//       ),
//     );
//   }
// }

import 'package:ecohealth/core/provider/connectivity_provider.dart';
import 'package:ecohealth/screens/helper_screens/no_connection_screen.dart';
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
      ],
      child: Consumer2<ThemeProvider, ConnectivityProvider>(
        builder: (context, themeProvider, connectivityProvider, child) {
          // Show loading while checking initial connection
          if (!connectivityProvider.hasInitialized) {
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
          }

          // Show no connection screen if offline
          if (!connectivityProvider.isConnected) {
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
          }

          // Normal app with router when connected
          return MaterialApp.router(
            debugShowCheckedModeBanner: false,
            title: 'EcoHealth',
            
            // Theme configuration
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.isDarkTheme ? ThemeMode.dark : ThemeMode.light,
            
            routerConfig: AppRouter.router,
          );
        },
      ),
    );
  }
}