import 'dart:io';

import 'package:home_widget/home_widget.dart';

/// Pushes streak + today's-log state to the home-screen widget
/// (Android AppWidget now; iOS WidgetKit once the extension target is added
/// — see docs/WIDGET_IOS_SETUP.md). The widget is a nicety: every call is
/// fire-and-forget and must never break an app flow.
class StreakWidgetService {
  StreakWidgetService._();

  static const String _appGroupId = 'group.com.ecocue.health';
  static const String _androidProvider = 'StreakWidgetProvider';

  /// Must match the WidgetKit `kind` string.
  static const String _iosWidgetKind = 'EcoCueStreakWidget';

  static bool _iosGroupConfigured = false;

  static String _localDay(DateTime now) =>
      '${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';

  /// Update the widget's data. [streak] is always written; [todayKg] and
  /// [loggedToday] only when known (the daily-log submit knows both, a
  /// profile refresh only knows the streak). The native side decides
  /// whether "logged today" is still true by comparing the stored day
  /// with the current date, so the widget self-corrects at midnight.
  static Future<void> update({
    required int streak,
    double? todayKg,
    bool loggedToday = false,
  }) async {
    try {
      if (Platform.isIOS && !_iosGroupConfigured) {
        await HomeWidget.setAppGroupId(_appGroupId);
        _iosGroupConfigured = true;
      }

      await HomeWidget.saveWidgetData<int>('streak', streak);
      if (todayKg != null) {
        await HomeWidget.saveWidgetData<String>(
            'today_kg', todayKg.toStringAsFixed(1));
      }
      if (loggedToday) {
        await HomeWidget.saveWidgetData<String>(
            'logged_day', _localDay(DateTime.now()));
      }

      await HomeWidget.updateWidget(
        name: _androidProvider,
        iOSName: _iosWidgetKind,
      );
    } catch (_) {
      // Never let the widget interfere with the app.
    }
  }
}
