// import 'package:ecohealth/constants/globals.dart';
// import 'package:flutter/material.dart';
// import 'package:health/health.dart';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:device_info_plus/device_info_plus.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'dart:io';
// import 'dart:async';

// class StepsWidget extends StatefulWidget {
//   const StepsWidget({super.key});

//   @override
//   State<StepsWidget> createState() => _StepsWidgetState();
// }

// class _StepsWidgetState extends State<StepsWidget> with WidgetsBindingObserver {
//   final health = Health();
//   int _steps = 0;
//   bool _isLoading = true;
//   bool _hasPermission = false;
//   Timer? _updateTimer;
//   bool _isHealthConnectInstalled = false;

//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addObserver(this);
//     _initializeSteps();
//     health.configure();
//   }

//   @override
//   void dispose() {
//     _updateTimer?.cancel();
//     WidgetsBinding.instance.removeObserver(this);
//     super.dispose();
//   }

//   @override
//   void didChangeAppLifecycleState(AppLifecycleState state) {
//     if (state == AppLifecycleState.resumed && _hasPermission) {
//       // Immediately update steps when app comes to foreground
//       loadSteps();
//     }
//   }

//   Future<void> _initializeSteps() async {
//     try {
//       // Check if Health Connect is available on Android
//       if (Platform.isAndroid) {
//         _isHealthConnectInstalled = await _checkHealthConnectAvailability();
//         if (!_isHealthConnectInstalled) {
//           await _showNoStepDataDialog();
//           setState(() => _isLoading = false);
//           return;
//         }
//       }

//       // Request permission with extended timeout
//       _hasPermission = await _requestHealthPermissions();

//       debugPrint('Permission granted: $_hasPermission');

//       if (_hasPermission) {
//         await loadStepsWithRetry();

//         // If no steps found after multiple attempts, guide user
//         if (_steps == 0) {
//           await _showNoStepDataDialog();
//         } else {
//           _startPeriodicUpdates();
//         }
//       } else {
//         // Show a user-friendly message about enabling permissions
//         await _showPermissionDialog();
//       }
//     } catch (e) {
//       debugPrint('Error initializing steps: $e');
//       await _showNoStepDataDialog();
//     }

//     if (mounted) {
//       setState(() => _isLoading = false);
//     }
//   }

//   Future<bool> _requestHealthPermissions() async {
//     try {
//       // Request both Health Connect and device sensor permissions
//       List<HealthDataType> types = [HealthDataType.STEPS];

//       // Also request activity recognition permission for fallback
//       if (Platform.isAndroid) {
//         await Permission.activityRecognition.request();
//       }

//       // Give more time for permission dialog
//       bool granted = await health.requestAuthorization(types);

//       // Wait a bit for Health Connect to sync
//       if (granted) {
//         await Future.delayed(const Duration(seconds: 2));
//       }

//       return granted;
//     } catch (e) {
//       debugPrint('Error requesting permissions: $e');
//       return false;
//     }
//   }

//   void _startPeriodicUpdates() {
//     // Update steps every 60 seconds when app is active
//     _updateTimer = Timer.periodic(const Duration(seconds: 60), (timer) {
//       if (_hasPermission && mounted) {
//         loadSteps();
//       }
//     });
//   }

//   Future<bool> _checkHealthConnectAvailability() async {
//     try {
//       final deviceInfo = DeviceInfoPlugin();
//       final androidInfo = await deviceInfo.androidInfo;

//       // Health Connect is built-in on Android 14+ (API 34+)
//       if (androidInfo.version.sdkInt >= 34) {
//         return true;
//       }

//       // For older versions, check if Health Connect app is installed
//       try {
//         final result = await health.requestAuthorization([
//           HealthDataType.STEPS,
//         ]);
//         return true; // If no exception, Health Connect is available
//       } catch (e) {
//         return false;
//       }
//     } catch (e) {
//       return false;
//     }
//   }

//   Future<void> _showNoStepDataDialog() async {
//     if (!mounted) return;

//     showDialog<void>(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext context) {
//         return AlertDialog(
//           backgroundColor: Colors.grey[900],
//           title: Text(
//             'No Step Data',
//             style: TextStyle(
//               color: Colors.white,
//               fontFamily: 'Lexend',
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           content: Text(
//             'To track steps, please:\n\n'
//             '1. Install Health Connect from Play Store\n'
//             '2. Open Google Fit → Settings → Enable "Sync with Health Connect"\n'
//             '3. Grant permissions when prompted',
//             style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: Text(
//                 'Skip',
//                 style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
//               ),
//             ),
//             TextButton(
//               onPressed: () {
//                 Navigator.pop(context);
//                 _openGoogleFit();
//               },
//               child: Text(
//                 'Open Google Fit',
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontFamily: 'Lexend',
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             ),
//             TextButton(
//               onPressed: () {
//                 Navigator.pop(context);
//                 _openHealthConnect();
//               },
//               child: Text(
//                 'Open Health Connect',
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontFamily: 'Lexend',
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             ),
//           ],
//         );
//       },
//     );
//   }

//   Future<void> _showPermissionDialog() async {
//     if (!mounted) return;

//     showDialog<void>(
//       context: context,
//       builder: (BuildContext context) {
//         return AlertDialog(
//           backgroundColor: Colors.grey[900],
//           title: Text(
//             'Permission Required',
//             style: TextStyle(
//               color: Colors.white,
//               fontFamily: 'Lexend',
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           content: Text(
//             'This app needs permission to read your step data. Please allow access in the next screen.',
//             style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: Text(
//                 'Cancel',
//                 style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
//               ),
//             ),
//             TextButton(
//               onPressed: () {
//                 Navigator.pop(context);
//                 _initializeSteps(); // Try again
//               },
//               child: Text(
//                 'Grant Permission',
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontFamily: 'Lexend',
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             ),
//           ],
//         );
//       },
//     );
//   }

//   Future<void> _openHealthConnect() async {
//     const packageName = 'com.google.android.apps.healthdata';
//     const url = 'package:$packageName';

//     try {
//       if (await canLaunchUrl(Uri.parse(url))) {
//         await launchUrl(Uri.parse(url));
//       } else {
//         // Fallback to Health Connect in Play Store
//         await _openHealthConnectPlayStore();
//       }
//     } catch (e) {
//       debugPrint('Error opening Health Connect: $e');
//       await _openHealthConnectPlayStore();
//     }
//   }

//   Future<void> _openGoogleFit() async {
//     const packageName = 'com.google.android.apps.fitness';
//     const url = 'package:$packageName';

//     try {
//       if (await canLaunchUrl(Uri.parse(url))) {
//         await launchUrl(Uri.parse(url));
//       } else {
//         // Fallback to Google Fit in Play Store
//         await _openGoogleFitPlayStore();
//       }
//     } catch (e) {
//       debugPrint('Error opening Google Fit: $e');
//       await _openGoogleFitPlayStore();
//     }
//   }

//   Future<void> _openHealthConnectPlayStore() async {
//     const url = 'market://details?id=com.google.android.apps.healthdata';
//     const webUrl =
//         'https://play.google.com/store/apps/details?id=com.google.android.apps.healthdata';

//     try {
//       if (await canLaunchUrl(Uri.parse(url))) {
//         await launchUrl(Uri.parse(url));
//       } else {
//         await launchUrl(Uri.parse(webUrl));
//       }
//     } catch (e) {
//       debugPrint('Error opening Health Connect Play Store: $e');
//     }
//   }

//   Future<void> _openGoogleFitPlayStore() async {
//     const url = 'market://details?id=com.google.android.apps.fitness';
//     const webUrl =
//         'https://play.google.com/store/apps/details?id=com.google.android.apps.fitness';

//     try {
//       if (await canLaunchUrl(Uri.parse(url))) {
//         await launchUrl(Uri.parse(url));
//       } else {
//         await launchUrl(Uri.parse(webUrl));
//       }
//     } catch (e) {
//       debugPrint('Error opening Google Fit Play Store: $e');
//     }
//   }

//   Future<void> loadStepsWithRetry() async {
//     // Try multiple times with increasing delays to ensure data is fetched
//     for (int attempt = 1; attempt <= 3; attempt++) {
//       await loadSteps();

//       if (_steps > 0) {
//         break; // Success, stop retrying
//       }

//       if (attempt < 3) {
//         debugPrint(
//           'Attempt $attempt failed, retrying in ${attempt * 2} seconds...',
//         );
//         await Future.delayed(Duration(seconds: attempt * 2));
//       }
//     }

//     // If still no steps, try fallback methods
//     if (_steps == 0) {
//       await loadStepsFromDeviceSensors();
//     }
//   }

//   //debug loadsteps
//   Future<void> loadSteps() async {
//     try {
//       debugPrint('Starting step loading process...');
//       final now = DateTime.now();
//       final startOfDay = DateTime(now.year, now.month, now.day);

//       // Method 1: Try getTotalStepsInInterval
//       int? steps = await health.getTotalStepsInInterval(startOfDay, now);
//       steps = globalStepCount;
//       debugPrint('getTotalStepsInInterval: $steps');

//       // Method 2: Raw data approach
//       if (steps == null || steps == 0) {
//         final raw = await health.getHealthDataFromTypes(
//           startTime: startOfDay,
//           endTime: now,
//           types: [HealthDataType.STEPS],
//         );

//         debugPrint('Raw data points: ${raw.length}');

//         int totalSteps = 0;
//         for (var dp in raw) {
//           if (dp.value is NumericHealthValue) {
//             totalSteps += (dp.value as NumericHealthValue).numericValue.toInt();
//           }
//         }

//         if (totalSteps > 0) {
//           steps = totalSteps;
//         }
//       }

//       // Method 3: Fallback
//       if (steps == null || steps == 0) {
//         await loadStepsFromDeviceSensors();
//       }

//       final finalSteps = steps ?? 0;
//       debugPrint('Final step count: $finalSteps');

//       if (mounted) {
//         setState(() {
//           _steps = finalSteps;
//         });

//         // CRITICAL: Update global step count
//         globalStepCount = finalSteps;
//         debugPrint('✅ Global step count updated: $globalStepCount');
//       }
//     } catch (e) {
//       debugPrint('loadSteps error: $e');
//       if (mounted) {
//         setState(() => _steps = 0);
//       }
//       globalStepCount = 0;
//     }
//   }

//   Future<void> loadStepsFromDeviceSensors() async {
//     try {
//       debugPrint('Attempting to load steps from device sensors...');

//       // Try to get step count from device sensors as fallback
//       if (Platform.isAndroid) {
//         // Check if activity recognition permission is granted
//         final status = await Permission.activityRecognition.status;
//         if (!status.isGranted) {
//           await Permission.activityRecognition.request();
//         }

//         // Try to get steps from various sources
//         final now = DateTime.now();
//         final startOfDay = DateTime(now.year, now.month, now.day);

//         // Try with a broader time range to catch any available data
//         final yesterday = startOfDay.subtract(const Duration(days: 1));

//         final rawData = await health.getHealthDataFromTypes(
//           startTime: yesterday,
//           endTime: now,
//           types: [HealthDataType.STEPS],
//         );

//         if (rawData.isNotEmpty) {
//           // Filter for today's data
//           int todaySteps = 0;
//           for (var dp in rawData) {
//             if (dp.dateFrom.isAfter(startOfDay) ||
//                 dp.dateFrom.isAtSameMomentAs(startOfDay)) {
//               if (dp.value is NumericHealthValue) {
//                 todaySteps +=
//                     (dp.value as NumericHealthValue).numericValue.toInt();
//               }
//             }
//           }

//           if (todaySteps > 0 && mounted) {
//             setState(() {
//               _steps = todaySteps;
//             });
//             globalStepCount = todaySteps;
//             debugPrint('Fallback step count from device sensors: $todaySteps');
//           }
//         }
//       }
//     } catch (e) {
//       debugPrint('Error loading steps from device sensors: $e');
//     }
//   }

//   String _formatSteps(int steps) {
//     if (steps >= 1000) {
//       return '${(steps / 1000).toStringAsFixed(1)}k';
//     }
//     return steps.toString();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: _hasPermission ? () => loadStepsWithRetry() : _initializeSteps,
//       child: Container(
//         padding: const EdgeInsets.all(20),
//         decoration: BoxDecoration(
//           color: Colors.transparent,
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(color: const Color(0xFF406633), width: 1),
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Text(
//                   'Steps',
//                   style: TextStyle(
//                     fontFamily: 'Lexend',
//                     color: Theme.of(context).textTheme.headlineSmall?.color,
//                     fontSize: 16,
//                     fontWeight: FontWeight.w400,
//                   ),
//                 ),
//                 if (_hasPermission && !_isLoading)
//                   Icon(
//                     Icons.refresh,
//                     size: 16,
//                     color: Theme.of(
//                       context,
//                     ).textTheme.headlineSmall?.color?.withAlpha(153),
//                   ),
//               ],
//             ),
//             const SizedBox(height: 8),
//             _isLoading
//                 ? const SizedBox(
//                   height: 32,
//                   child: Center(
//                     child: SizedBox(
//                       height: 20,
//                       width: 20,
//                       child: CircularProgressIndicator(strokeWidth: 2),
//                     ),
//                   ),
//                 )
//                 : Text(
//                   _hasPermission ? _formatSteps(_steps) : 'Tap to enable',
//                   style: TextStyle(
//                     fontFamily: 'Lexend',
//                     color: Theme.of(context).textTheme.headlineSmall?.color,
//                     fontSize: 32,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//           ],
//         ),
//       ),
//     );
//   }
// }

import 'package:ecohealth/constants/globals.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:health/health.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import 'dart:async';

class StepsWidget extends StatefulWidget {
  const StepsWidget({super.key});

  @override
  State<StepsWidget> createState() => _StepsWidgetState();
}

class _StepsWidgetState extends State<StepsWidget> with WidgetsBindingObserver {
  final health = Health();
  int _steps = 0;
  bool _isLoading = true;
  bool _hasPermission = false;
  Timer? _updateTimer;
  bool _isHealthConnectInstalled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeSteps();
    health.configure();
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _hasPermission) {
      // Immediately update steps when app comes to foreground
      loadSteps();
    }
  }

  Future<void> _initializeSteps() async {
    try {
      // Check if Health Connect is available on Android
      if (Platform.isAndroid) {
        _isHealthConnectInstalled = await _checkHealthConnectAvailability();
        if (!_isHealthConnectInstalled) {
          await _showNoStepDataDialog();
          setState(() => _isLoading = false);
          return;
        }
      }

      // Request permission with extended timeout
      _hasPermission = await _requestHealthPermissions();

      debugPrint('Permission granted: $_hasPermission');

      if (_hasPermission) {
        await loadStepsWithRetry();

        // If no steps found after multiple attempts, guide user
        if (_steps == 0) {
          await _showNoStepDataDialog();
        } else {
          _startPeriodicUpdates();
        }
      } else {
        // Show a user-friendly message about enabling permissions
        await _showPermissionDialog();
      }
    } catch (e) {
      debugPrint('Error initializing steps: $e');
      await _showNoStepDataDialog();
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<bool> _requestHealthPermissions() async {
    try {
      // Request both Health Connect and device sensor permissions
      List<HealthDataType> types = [HealthDataType.STEPS];

      // Also request activity recognition permission for fallback
      if (Platform.isAndroid) {
        await Permission.activityRecognition.request();
      }

      // Give more time for permission dialog
      bool granted = await health.requestAuthorization(types);

      // Wait a bit for Health Connect to sync
      if (granted) {
        await Future.delayed(const Duration(seconds: 2));
      }

      return granted;
    } catch (e) {
      debugPrint('Error requesting permissions: $e');
      return false;
    }
  }

  void _startPeriodicUpdates() {
    // Update steps every 60 seconds when app is active
    _updateTimer = Timer.periodic(const Duration(seconds: 60), (timer) {
      if (_hasPermission && mounted) {
        loadSteps();
      }
    });
  }

  Future<bool> _checkHealthConnectAvailability() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      final androidInfo = await deviceInfo.androidInfo;

      // Health Connect is built-in on Android 14+ (API 34+)
      if (androidInfo.version.sdkInt >= 34) {
        return true;
      }

      // For older versions, check if Health Connect app is installed
      try {
        final result = await health.requestAuthorization([
          HealthDataType.STEPS,
        ]);
        return true; // If no exception, Health Connect is available
      } catch (e) {
        return false;
      }
    } catch (e) {
      return false;
    }
  }

  Future<void> _showNoStepDataDialog() async {
    if (!mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          title: Text(
            'Setup Step Tracking',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Lexend',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'To track your steps, please sync Google Fit with Google Health Connect in the Google Fit app settings.\n\n'
            'Steps:\n'
            '1. Open Google Fit app\n'
            '2. Go to Settings\n'
            '3. Enable "Sync with Health Connect"\n'
            '4. Grant permissions when prompted',
            style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
          ),
          actions: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Skip',
                    style: TextStyle(
                      color: Colors.white70,
                      fontFamily: 'Lexend',
                    ),
                  ),
                ),
                SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _openGoogleFit();
                  },
                  child: Text(
                    'Open Google Fit',
                    style: TextStyle(
                      color: context.logOutButtonTextColor,
                      fontFamily: 'Lexend',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _openHealthConnect();
                  },
                  child: Text(
                    'Open Health Connect',
                    style: TextStyle(
                      color: context.logOutButtonTextColor,
                      fontFamily: 'Lexend',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<void> _showPermissionDialog() async {
    if (!mounted) return;

    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          title: Text(
            'Permission Required',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Lexend',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'This app needs permission to read your step data. Please allow access in the next screen.',
            style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancel',
                style: TextStyle(color: Colors.white70, fontFamily: 'Lexend'),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _initializeSteps(); // Try again
              },
              child: Text(
                'Grant Permission',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openHealthConnect() async {
    const packageName = 'com.google.android.apps.healthdata';
    const url = 'package:$packageName';

    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        // Fallback to Health Connect in Play Store
        await _openHealthConnectPlayStore();
      }
    } catch (e) {
      debugPrint('Error opening Health Connect: $e');
      await _openHealthConnectPlayStore();
    }
  }

  Future<void> _openGoogleFit() async {
    const packageName = 'com.google.android.apps.fitness';
    const url = 'package:$packageName';

    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        // Fallback to Google Fit in Play Store
        await _openGoogleFitPlayStore();
      }
    } catch (e) {
      debugPrint('Error opening Google Fit: $e');
      await _openGoogleFitPlayStore();
    }
  }

  Future<void> _openHealthConnectPlayStore() async {
    const url = 'market://details?id=com.google.android.apps.healthdata';
    const webUrl =
        'https://play.google.com/store/apps/details?id=com.google.android.apps.healthdata';

    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        await launchUrl(Uri.parse(webUrl));
      }
    } catch (e) {
      debugPrint('Error opening Health Connect Play Store: $e');
    }
  }

  Future<void> _openGoogleFitPlayStore() async {
    const url = 'market://details?id=com.google.android.apps.fitness';
    const webUrl =
        'https://play.google.com/store/apps/details?id=com.google.android.apps.fitness';

    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        await launchUrl(Uri.parse(webUrl));
      }
    } catch (e) {
      debugPrint('Error opening Google Fit Play Store: $e');
    }
  }

  Future<void> loadStepsWithRetry() async {
    // Try multiple times with increasing delays to ensure data is fetched
    for (int attempt = 1; attempt <= 3; attempt++) {
      await loadSteps();

      if (_steps > 0) {
        break; // Success, stop retrying
      }

      if (attempt < 3) {
        debugPrint(
          'Attempt $attempt failed, retrying in ${attempt * 2} seconds...',
        );
        await Future.delayed(Duration(seconds: attempt * 2));
      }
    }

    // If still no steps, try fallback methods
    if (_steps == 0) {
      await loadStepsFromDeviceSensors();
    }
  }

  //debug loadsteps
  Future<void> loadSteps() async {
    try {
      debugPrint('Starting step loading process...');
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);

      // Method 1: Try getTotalStepsInInterval
      int? steps = await health.getTotalStepsInInterval(startOfDay, now);
      steps = globalStepCount;
      debugPrint('getTotalStepsInInterval: $steps');

      // Method 2: Raw data approach
      if (steps == null || steps == 0) {
        final raw = await health.getHealthDataFromTypes(
          startTime: startOfDay,
          endTime: now,
          types: [HealthDataType.STEPS],
        );

        debugPrint('Raw data points: ${raw.length}');

        int totalSteps = 0;
        for (var dp in raw) {
          if (dp.value is NumericHealthValue) {
            totalSteps += (dp.value as NumericHealthValue).numericValue.toInt();
          }
        }

        if (totalSteps > 0) {
          steps = totalSteps;
        }
      }

      // Method 3: Fallback
      if (steps == null || steps == 0) {
        await loadStepsFromDeviceSensors();
      }

      final finalSteps = steps ?? 0;
      debugPrint('Final step count: $finalSteps');

      if (mounted) {
        setState(() {
          _steps = finalSteps;
        });

        // CRITICAL: Update global step count
        globalStepCount = finalSteps;
        debugPrint('✅ Global step count updated: $globalStepCount');
      }
    } catch (e) {
      debugPrint('loadSteps error: $e');
      if (mounted) {
        setState(() => _steps = 0);
      }
      globalStepCount = 0;
    }
  }

  Future<void> loadStepsFromDeviceSensors() async {
    try {
      debugPrint('Attempting to load steps from device sensors...');

      // Try to get step count from device sensors as fallback
      if (Platform.isAndroid) {
        // Check if activity recognition permission is granted
        final status = await Permission.activityRecognition.status;
        if (!status.isGranted) {
          await Permission.activityRecognition.request();
        }

        // Try to get steps from various sources
        final now = DateTime.now();
        final startOfDay = DateTime(now.year, now.month, now.day);

        // Try with a broader time range to catch any available data
        final yesterday = startOfDay.subtract(const Duration(days: 1));

        final rawData = await health.getHealthDataFromTypes(
          startTime: yesterday,
          endTime: now,
          types: [HealthDataType.STEPS],
        );

        if (rawData.isNotEmpty) {
          // Filter for today's data
          int todaySteps = 0;
          for (var dp in rawData) {
            if (dp.dateFrom.isAfter(startOfDay) ||
                dp.dateFrom.isAtSameMomentAs(startOfDay)) {
              if (dp.value is NumericHealthValue) {
                todaySteps +=
                    (dp.value as NumericHealthValue).numericValue.toInt();
              }
            }
          }

          if (todaySteps > 0 && mounted) {
            setState(() {
              _steps = todaySteps;
            });
            globalStepCount = todaySteps;
            debugPrint('Fallback step count from device sensors: $todaySteps');
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading steps from device sensors: $e');
    }
  }

  String _formatSteps(int steps) {
    if (steps >= 1000) {
      return '${(steps / 1000).toStringAsFixed(1)}k';
    }
    return steps.toString();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _hasPermission ? () => loadStepsWithRetry() : _initializeSteps,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF406633), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Steps',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: Theme.of(context).textTheme.headlineSmall?.color,
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                if (_hasPermission && !_isLoading)
                  Icon(
                    Icons.refresh,
                    size: 16,
                    color: Theme.of(
                      context,
                    ).textTheme.headlineSmall?.color?.withAlpha(153),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _isLoading
                ? const SizedBox(
                  height: 32,
                  child: Center(
                    child: SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
                : Text(
                  _hasPermission ? _formatSteps(_steps) : 'Tap to enable',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    color: Theme.of(context).textTheme.headlineSmall?.color,
                    fontSize: 32,
                    fontWeight: FontWeight.w600,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
