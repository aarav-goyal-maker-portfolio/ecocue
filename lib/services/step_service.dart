import 'package:flutter/material.dart';
import 'package:health/health.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:device_info_plus/device_info_plus.dart';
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
      _loadSteps();
    } else if (state == AppLifecycleState.paused) {
      // Optional: You could pause the timer here to save battery
      // _updateTimer?.cancel();
    }
  }

  Future<void> _initializeSteps() async {
    try {
      // Check if Health Connect is available on Android
      if (Platform.isAndroid) {
        final isAvailable = await _checkHealthConnectAvailability();
        if (!isAvailable) {
          await _showHealthConnectDialog();
          setState(() => _isLoading = false);
          return;
        }
      }

      // Request permission
      _hasPermission = await health.requestAuthorization([
        HealthDataType.STEPS,
      ]);

      debugPrint('Permission granted: $_hasPermission');

      if (_hasPermission) {
        await _loadSteps();

        // If no steps found, guide user to connect data sources
        if (_steps == 0) {
          await _checkAndPromptDataSources();
        } else {
          _startPeriodicUpdates();
        }
      } else {
        // Show a user-friendly message about enabling permissions
        await _showPermissionDialog();
      }
    } catch (e) {
      debugPrint('Error initializing steps: $e');
      await _showGenericErrorDialog();
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _startPeriodicUpdates() {
    // Update steps every 60 seconds when app is active
    _updateTimer = Timer.periodic(const Duration(seconds: 60), (timer) {
      if (_hasPermission && mounted) {
        _loadSteps();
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

      // For older versions, we'll just try to request permissions
      // and handle the error if Health Connect is not available
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> _showHealthConnectDialog() async {
    if (!mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Health Connect Required'),
          content: const Text(
            'To track steps, please install Health Connect from the Play Store.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _openPlayStore();
              },
              child: const Text('Install'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _checkAndPromptDataSources() async {
    if (!mounted) return;

    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Connect Your Step Data'),
          content: const Text(
            'No step data found. Please open Health Connect and connect your fitness app (like Google Fit, Samsung Health, or Fitbit) to start tracking steps.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Skip'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _openHealthConnect();
              },
              child: const Text('Open Health Connect'),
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
          title: const Text('Permission Required'),
          content: const Text(
            'This app needs permission to read your step data. Please allow access in the next screen.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _initializeSteps(); // Try again
              },
              child: const Text('Grant Permission'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showGenericErrorDialog() async {
    if (!mounted) return;

    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Step Tracking Unavailable'),
          content: const Text(
            'Unable to access step data. Make sure you have a fitness app like Google Fit installed and Health Connect is set up.\n\n'
            'In Google Fit, go to the Journal tab → enable "Sync with Health Connect".',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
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
        await _openPlayStore();
      }
    } catch (e) {
      debugPrint('Error opening Health Connect: $e');
      await _openPlayStore();
    }
  }

  Future<void> _openPlayStore() async {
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
      debugPrint('Error opening Play Store: $e');
    }
  }

  //   Future<void> _loadSteps() async {
  //     try {
  //       final now = DateTime.now();
  //       final startOfDay = DateTime(now.year, now.month, now.day);

  //       // Try multiple approaches to get step data
  //       int? steps;

  //       // Method 1: getTotalStepsInInterval
  //       steps = await health.getTotalStepsInInterval(startOfDay, now);

  //       // Method 2: If no steps, try getting raw data points
  //       if (steps == null || steps == 0) {
  //         final dataPoints = await health.getHealthDataFromTypes(
  //  types: [HealthDataType.STEPS], startTime: startOfDay, endTime: now,
  //         );

  //         if (dataPoints.isNotEmpty) {
  //           steps = dataPoints
  //               .where((point) => point.type == HealthDataType.STEPS)
  //               .map((point) => point.value as int? ?? 0)
  //               .fold<int>(0, (sum, value) => sum + value);
  //         }
  //       }

  //       debugPrint('Final steps count: $steps');

  //       if (mounted) {
  //         setState(() {
  //           _steps = steps ?? 0;
  //         });
  //       }
  //     } catch (e) {
  //       debugPrint('Error loading steps: $e');
  //       if (mounted) {
  //         setState(() {
  //           _steps = 0;
  //         });
  //       }
  //     }
  //   }

  Future<void> _loadSteps() async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);

      int? steps = await health.getTotalStepsInInterval(startOfDay, now);
      debugPrint('getTotalStepsInInterval: $steps');

      // Fallback: Raw data
      if (steps == null || steps == 0) {
        final raw = await health.getHealthDataFromTypes(
          startTime: startOfDay,
          endTime: now,
          types: [HealthDataType.STEPS],
        );

        debugPrint('Raw data points: ${raw.length}');
        for (var dp in raw) {
          print(
            'Step data → value: ${dp.value}, unit: ${dp.unit}, source: ${dp.sourceName}',
          );
        }

        // if (raw.isNotEmpty) {
        //   steps = raw
        //       .where((p) => p.type == HealthDataType.STEPS)
        //       .map((p) {
        //         final v = p.value;
        //         if (v is int) return v;
        //         if (v is double) return v.round();
        //         return 0;
        //       })
        //       .fold(0, (a, b) => a + b);
        // }
      }

      debugPrint('Final step count: $steps');

      if (mounted) {
        setState(() => _steps = steps ?? 0);
      }
    } catch (e) {
      debugPrint('loadSteps error: $e');
      if (mounted) setState(() => _steps = 0);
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
      onTap: _hasPermission ? _loadSteps : _initializeSteps,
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
                    ).textTheme.headlineSmall?.color?.withOpacity(0.6),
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
