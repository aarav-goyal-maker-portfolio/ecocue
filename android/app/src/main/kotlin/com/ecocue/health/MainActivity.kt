package com.ecocue.health

import android.app.NotificationChannel
import android.app.NotificationManager
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    createNotificationChannel()
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    // One-tap "add widget" system prompt (Android 8+ launchers).
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.ecocue.health/widget")
      .setMethodCallHandler { call, result ->
        if (call.method == "requestPinWidget") {
          result.success(requestPinWidget())
        } else {
          result.notImplemented()
        }
      }
  }

  private fun requestPinWidget(): Boolean {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
    val manager = getSystemService(AppWidgetManager::class.java) ?: return false
    if (!manager.isRequestPinAppWidgetSupported) return false
    return try {
      manager.requestPinAppWidget(
        ComponentName(this, StreakWidgetProvider::class.java), null, null
      )
    } catch (e: Exception) {
      false
    }
  }

  private fun createNotificationChannel() {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return

    val channelId = getString(R.string.default_notification_channel_id)
    val channelName = "EcoCue"
    val channelDescription = "EcoCue notifications"
    val importance = NotificationManager.IMPORTANCE_HIGH

    val channel = NotificationChannel(channelId, channelName, importance).apply {
      description = channelDescription
      enableVibration(true)
    }

    val notificationManager =
      getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    notificationManager.createNotificationChannel(channel)
  }
}
