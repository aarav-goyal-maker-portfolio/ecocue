package com.ecocue.health

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.DashPathEffect
import android.graphics.Paint
import android.graphics.RectF
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.max

/**
 * Home-screen streak widget: streak + status on the left, a 7-day bar
 * chart (with optional goal line) on the right. Data is pushed from
 * Flutter (StreakWidgetService); "logged today" and the chart are
 * re-derived on every update so the widget self-corrects after midnight.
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
        val chartJson = prefs.all["chart_data"] as? String

        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val loggedToday = loggedDay == today

        val status = when {
            loggedToday && todayKg != null -> "Today: $todayKg kg ✓"
            loggedToday -> "Logged today ✓"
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

        val chart = renderChart(chartJson)

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.streak_widget)
            views.setTextViewText(R.id.widget_streak, streak.toString())
            views.setTextViewText(R.id.widget_status, status)
            if (chart != null) {
                views.setImageViewBitmap(R.id.widget_chart, chart)
                views.setViewVisibility(R.id.widget_chart, android.view.View.VISIBLE)
            } else {
                views.setViewVisibility(R.id.widget_chart, android.view.View.GONE)
            }
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    /**
     * Draw the 7-day bar chart off-screen. Bars are white (today solid,
     * past days translucent, over-goal days amber); unlogged days show a
     * faint dot; the goal is a dashed line. Fixed 2x-density canvas —
     * the ImageView scales it down crisply.
     */
    private fun renderChart(chartJson: String?): Bitmap? {
        if (chartJson == null) return null
        return try {
            val json = JSONObject(chartJson)
            val valuesArr = json.getJSONArray("values")
            val labelsArr = json.getJSONArray("labels")
            if (valuesArr.length() == 0) return null

            val values = DoubleArray(valuesArr.length()) { valuesArr.getDouble(it) }
            val labels = Array(labelsArr.length()) { labelsArr.getString(it) }
            val goal = if (json.isNull("goal")) null else json.getDouble("goal")

            // Nothing logged at all → no chart (the status line carries it).
            if (values.none { it >= 0 } ) return null

            val w = 460f
            val h = 230f
            val labelZone = 34f
            val topPad = 14f
            val bmp = Bitmap.createBitmap(w.toInt(), h.toInt(), Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)

            var maxVal = values.filter { it >= 0 }.maxOrNull() ?: 1.0
            if (goal != null) maxVal = max(maxVal, goal)
            maxVal = max(maxVal * 1.12, 0.1)

            val n = values.size
            val slot = w / n
            val barW = slot * 0.52f
            val chartH = h - labelZone - topPad

            val barPaint = Paint(Paint.ANTI_ALIAS_FLAG)
            val dotPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.argb(70, 255, 255, 255)
            }
            val labelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.argb(160, 255, 255, 255)
                textSize = 24f
                textAlign = Paint.Align.CENTER
            }

            for (i in 0 until n) {
                val cx = slot * i + slot / 2f
                val v = values[i]
                if (v >= 0) {
                    val frac = (v / maxVal).toFloat().coerceIn(0.04f, 1f)
                    val top = topPad + chartH * (1f - frac)
                    val isToday = i == n - 1
                    val overGoal = goal != null && v > goal
                    barPaint.color = when {
                        overGoal -> Color.argb(if (isToday) 255 else 200, 255, 202, 87)
                        isToday -> Color.WHITE
                        else -> Color.argb(165, 255, 255, 255)
                    }
                    canvas.drawRoundRect(
                        RectF(cx - barW / 2, top, cx + barW / 2, topPad + chartH),
                        barW / 2, barW / 2, barPaint
                    )
                } else {
                    canvas.drawCircle(cx, topPad + chartH - 5f, 5f, dotPaint)
                }
                if (i < labels.size) {
                    canvas.drawText(labels[i], cx, h - 8f, labelPaint)
                }
            }

            if (goal != null && goal <= maxVal) {
                val gy = topPad + chartH * (1f - (goal / maxVal).toFloat())
                val goalPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = Color.argb(210, 255, 255, 255)
                    strokeWidth = 3f
                    style = Paint.Style.STROKE
                    pathEffect = DashPathEffect(floatArrayOf(10f, 8f), 0f)
                }
                canvas.drawLine(0f, gy, w, gy, goalPaint)
            }

            bmp
        } catch (e: Exception) {
            null
        }
    }
}
