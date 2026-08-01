import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

/// Pushes streak + today's-log state + a 7-day chart to the home-screen
/// widget (Android AppWidget; iOS WidgetKit once the extension target is
/// added — see WIDGET_IOS_SETUP.md). The widget is a nicety: every call
/// is fire-and-forget and must never break an app flow.
class StreakWidgetService {
  StreakWidgetService._();

  static const String _appGroupId = 'group.com.ecocue.health';
  static const String _androidProvider = 'StreakWidgetProvider';

  /// Must match the WidgetKit `kind` string.
  static const String _iosWidgetKind = 'EcoCueStreakWidget';

  /// Native channel for Android's "pin widget" system prompt.
  static const MethodChannel _channel =
      MethodChannel('com.ecocue.health/widget');

  static bool _iosGroupConfigured = false;

  static String _localDay(DateTime now) =>
      '${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';

  static Future<void> _configureIosGroup() async {
    if (Platform.isIOS && !_iosGroupConfigured) {
      await HomeWidget.setAppGroupId(_appGroupId);
      _iosGroupConfigured = true;
    }
  }

  static Future<void> _reload() => HomeWidget.updateWidget(
        name: _androidProvider,
        iOSName: _iosWidgetKind,
      );

  /// Update the widget's headline data. [streak] is always written;
  /// [todayKg] and [loggedToday] only when known (the daily-log submit
  /// knows both, a profile refresh only knows the streak). The native
  /// side decides whether "logged today" is still true by comparing the
  /// stored day with the current date, so the widget self-corrects at
  /// midnight.
  static Future<void> update({
    required int streak,
    double? todayKg,
    bool loggedToday = false,
  }) async {
    try {
      await _configureIosGroup();

      await HomeWidget.saveWidgetData<int>('streak', streak);
      if (todayKg != null) {
        await HomeWidget.saveWidgetData<String>(
            'today_kg', todayKg.toStringAsFixed(1));
      }
      if (loggedToday) {
        await HomeWidget.saveWidgetData<String>(
            'logged_day', _localDay(DateTime.now()));
      }

      await _reload();
    } catch (_) {
      // Never let the widget interfere with the app.
    }
  }

  /// Push the last-7-days series for the widget's mini chart. [last7] is
  /// oldest→today; null entries are unlogged days (stored as -1 — JSON
  /// nulls are awkward to read defensively from Kotlin/Swift). [goalKg]
  /// draws the dashed target line.
  static Future<void> updateChart({
    required List<double?> last7,
    required List<String> labels,
    double? goalKg,
  }) async {
    try {
      await _configureIosGroup();

      await HomeWidget.saveWidgetData<String>(
        'chart_data',
        jsonEncode({
          'values': last7
              .map((v) => v == null ? -1 : double.parse(v.toStringAsFixed(2)))
              .toList(),
          'labels': labels,
          'goal': goalKg,
        }),
      );

      await _reload();
    } catch (_) {
      // Never let the widget interfere with the app.
    }
  }

  /// Android 8+: ask the launcher to offer pinning the widget right now.
  /// Returns false when unsupported (or on iOS, where no API exists —
  /// callers show manual instructions instead).
  static Future<bool> requestPin() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('requestPinWidget') ?? false;
    } catch (_) {
      return false;
    }
  }
}
