package com.ecocue.health

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Home-screen streak widget. Data is pushed from Flutter via the
 * home_widget plugin (StreakWidgetService); this provider re-renders on
 * those pushes and on the periodic update, recomputing "logged today" from
 * the stored day so the state self-corrects after midnight.
 */
class StreakWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = HomeWidgetPlugin.getData(context)
        // Values may arrive as Int or Long depending on plugin version —
        // read defensively.
        val streak = (prefs.all["streak"] as? Number)?.toInt() ?: 0
        val todayKg = prefs.all["today_kg"] as? String
        val loggedDay = prefs.all["logged_day"] as? String

        val today =
            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val loggedToday = loggedDay == today

        val status = when {
            loggedToday && todayKg != null -> "Today: $todayKg kg CO₂e  ✓"
            loggedToday -> "Logged today  ✓"
            else -> "Tap to log today"
        }

        val launchIntent =
            context.packageManager.getLaunchIntentForPackage(context.packageName)
        val pendingIntent = PendingIntent.getActivity(
            context,
            0,
            launchIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.streak_widget)
            views.setTextViewText(R.id.widget_streak, streak.toString())
            views.setTextViewText(
                R.id.widget_streak_label,
                if (streak == 1) "day streak" else "day streak"
            )
            views.setTextViewText(R.id.widget_status, status)
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
