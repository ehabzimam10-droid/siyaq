package com.siyaq.siyaq

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject

object MeeqafWidgetHelper {
    const val ACTION_TOGGLE_TASK = "com.siyaq.siyaq.ACTION_WIDGET_TOGGLE_TASK"
    const val ACTION_REFRESH = "com.siyaq.siyaq.ACTION_WIDGET_REFRESH"
    const val EXTRA_TASK_ID = "extra_task_id"
    const val EXTRA_DATE_KEY = "extra_date_key"

    private const val FLUTTER_PREFS_NAME = "FlutterSharedPreferences"
    private const val KEY_WIDGET_DATA = "flutter.meeqaf_widget_data_v1"
    private const val KEY_COMPLETIONS = "flutter.siyaq_task_completions_v1"

    fun updateAllWidgets(context: Context) {
        val manager = AppWidgetManager.getInstance(context)

        for (id in manager.getAppWidgetIds(ComponentName(context, MeeqafTasksWidgetProvider::class.java))) {
            renderTasksWidget(context, manager, id)
        }
        for (id in manager.getAppWidgetIds(ComponentName(context, MeeqafCompactWidgetProvider::class.java))) {
            renderCompactWidget(context, manager, id)
        }
        for (id in manager.getAppWidgetIds(ComponentName(context, MeeqafPrayersWidgetProvider::class.java))) {
            renderPrayersWidget(context, manager, id)
        }
        for (id in manager.getAppWidgetIds(ComponentName(context, MeeqafProgressWidgetProvider::class.java))) {
            renderProgressWidget(context, manager, id)
        }
        for (id in manager.getAppWidgetIds(ComponentName(context, MeeqafAgendaWidgetProvider::class.java))) {
            renderAgendaWidget(context, manager, id)
        }
    }

    fun toggleTaskCompletionFromWidget(context: Context, dateKey: String, taskId: String) {
        if (dateKey.isEmpty() || taskId.isEmpty()) return
        val prefs = context.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)

        // 1) Update Flutter's canonical per-date completion map
        val rawComp = prefs.getString(KEY_COMPLETIONS, null)
        val compRoot = try {
            if (!rawComp.isNullOrEmpty()) JSONObject(rawComp) else JSONObject()
        } catch (_: Exception) {
            JSONObject()
        }

        val dayObj = compRoot.optJSONObject(dateKey) ?: JSONObject()
        val currentStatus = dayObj.optString(taskId, "pending")
        val nextStatus = if (currentStatus == "completed") "pending" else "completed"
        if (nextStatus == "completed") {
            dayObj.put(taskId, "completed")
            compRoot.put(dateKey, dayObj)
        } else {
            dayObj.remove(taskId)
            if (dayObj.length() == 0) {
                compRoot.remove(dateKey)
            } else {
                compRoot.put(dateKey, dayObj)
            }
        }

        // 2) Update widget snapshot in-place for instantaneous Home Screen redraw
        val rawWidget = prefs.getString(KEY_WIDGET_DATA, null)
        val updatedWidgetJson = if (!rawWidget.isNullOrEmpty()) {
            try {
                val root = JSONObject(rawWidget)
                val tasksArr = root.optJSONArray("tasks") ?: JSONArray()
                var delta = 0
                var overdueDelta = 0
                for (i in 0 until tasksArr.length()) {
                    val item = tasksArr.optJSONObject(i) ?: continue
                    if (item.optString("id") == taskId) {
                        val oldS = item.optString("status", "pending")
                        val wasOverdue = item.optBoolean("isOverdue", false)
                        item.put("status", nextStatus)
                        if (oldS != "completed" && nextStatus == "completed") {
                            delta = 1
                            if (wasOverdue) overdueDelta = -1
                        }
                        if (oldS == "completed" && nextStatus != "completed") {
                            delta = -1
                            if (wasOverdue) overdueDelta = 1
                        }
                    }
                }
                val newDone = (root.optInt("completedCount", 0) + delta).coerceAtLeast(0)
                val newOverdue = (root.optInt("overdueCount", 0) + overdueDelta).coerceAtLeast(0)
                root.put("completedCount", newDone)
                root.put("overdueCount", newOverdue)
                root.toString()
            } catch (_: Exception) {
                rawWidget
            }
        } else {
            null
        }

        val editor = prefs.edit().putString(KEY_COMPLETIONS, compRoot.toString())
        if (updatedWidgetJson != null) {
            editor.putString(KEY_WIDGET_DATA, updatedWidgetJson)
        }
        editor.apply()

        updateAllWidgets(context)
    }

    private fun openAppPendingIntent(context: Context, requestCode: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun togglePendingIntent(
        context: Context,
        dateKey: String,
        taskId: String,
        requestCode: Int
    ): PendingIntent {
        val intent = Intent(context, MeeqafTasksWidgetProvider::class.java).apply {
            action = ACTION_TOGGLE_TASK
            putExtra(EXTRA_DATE_KEY, dateKey)
            putExtra(EXTRA_TASK_ID, taskId)
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun refreshPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, MeeqafTasksWidgetProvider::class.java).apply {
            action = ACTION_REFRESH
        }
        return PendingIntent.getBroadcast(
            context,
            9001,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun colorOf(context: Context, resId: Int): Int =
        ContextCompat.getColor(context, resId)

    private fun bindTaskListRows(
        context: Context,
        views: RemoteViews,
        widgetId: Int,
        dateKey: String,
        isAr: Boolean,
        tasks: JSONArray,
        rowIds: IntArray,
        titleIds: IntArray,
        timeIds: IntArray,
        checkIds: IntArray,
        requestCodeBase: Int
    ) {
        val primaryColor = colorOf(context, R.color.meeqaf_widget_text_primary)
        val mutedColor = colorOf(context, R.color.meeqaf_widget_text_muted)
        val goldColor = colorOf(context, R.color.meeqaf_widget_accent_gold)
        val tealColor = colorOf(context, R.color.meeqaf_widget_accent_teal)

        for (i in rowIds.indices) {
            if (i < tasks.length()) {
                val item = tasks.getJSONObject(i)
                val taskId = item.optString("id", "")
                val title = item.optString("title", "")
                val time = item.optString("time", "")
                val status = item.optString("status", "pending")
                val isOverdue = item.optBoolean("isOverdue", false)
                val isDone = status == "completed"

                views.setViewVisibility(rowIds[i], View.VISIBLE)
                views.setInt(
                    rowIds[i],
                    "setBackgroundResource",
                    if (!isDone && isOverdue) R.drawable.meeqaf_widget_row_overdue_bg
                    else R.drawable.meeqaf_widget_row_bg
                )
                views.setTextViewText(titleIds[i], if (isDone) "✓ $title" else title)
                views.setTextColor(titleIds[i], if (isDone) mutedColor else primaryColor)

                val sub = if (!isDone && isOverdue) {
                    if (isAr) "$time · فات وقتها" else "$time · Overdue"
                } else {
                    time
                }
                views.setTextViewText(timeIds[i], sub)
                views.setTextColor(timeIds[i], if (!isDone && isOverdue) goldColor else mutedColor)

                views.setTextViewText(checkIds[i], if (isDone) "✓" else "○")
                views.setTextColor(checkIds[i], if (isDone) tealColor else primaryColor)
                views.setOnClickPendingIntent(
                    checkIds[i],
                    togglePendingIntent(context, dateKey, taskId, requestCodeBase + widgetId * 10 + i)
                )
                views.setOnClickPendingIntent(
                    rowIds[i],
                    openAppPendingIntent(context, requestCodeBase + 1000 + i)
                )
            } else {
                views.setViewVisibility(rowIds[i], View.GONE)
            }
        }
    }

    // Widget 1: Today Tasks & Prayer (4x2)
    fun renderTasksWidget(context: Context, manager: AppWidgetManager, widgetId: Int) {
        val views = RemoteViews(context.packageName, R.layout.meeqaf_tasks_widget)
        views.setOnClickPendingIntent(R.id.widget_header, openAppPendingIntent(context, 100))
        views.setOnClickPendingIntent(R.id.widget_refresh_btn, refreshPendingIntent(context))

        val prefs = context.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_WIDGET_DATA, null)

        val rowIds = intArrayOf(R.id.task_row_0, R.id.task_row_1, R.id.task_row_2, R.id.task_row_3)
        val titleIds = intArrayOf(R.id.task_title_0, R.id.task_title_1, R.id.task_title_2, R.id.task_title_3)
        val timeIds = intArrayOf(R.id.task_time_0, R.id.task_time_1, R.id.task_time_2, R.id.task_time_3)
        val checkIds = intArrayOf(R.id.task_check_0, R.id.task_check_1, R.id.task_check_2, R.id.task_check_3)

        if (raw.isNullOrEmpty()) {
            views.setViewVisibility(R.id.empty_tasks_view, View.VISIBLE)
            for (r in rowIds) views.setViewVisibility(r, View.GONE)
            manager.updateAppWidget(widgetId, views)
            return
        }

        try {
            val root = JSONObject(raw)
            val isAr = root.optBoolean("isArabic", true)
            val dateKey = root.optString("dateKey", "")
            val dateLabel = root.optString("dateLabel", "")
            val nextPrayerName = root.optString("nextPrayerName", "")
            val nextPrayerTime = root.optString("nextPrayerTime", "")
            val doneCount = root.optInt("completedCount", 0)
            val totalCount = root.optInt("totalCount", 0)
            val tasks = root.optJSONArray("tasks") ?: JSONArray()

            views.setTextViewText(R.id.widget_title, if (isAr) "ميقاف" else "Meeqaf")
            views.setTextViewText(
                R.id.widget_prayer_pill,
                if (nextPrayerName.isNotEmpty()) "🕌 $nextPrayerName · $nextPrayerTime"
                else (if (isAr) "🕌 مواقيت الصلاة" else "🕌 Prayer Times")
            )
            views.setTextViewText(R.id.widget_date_text, dateLabel)
            views.setTextViewText(R.id.widget_progress_text, "$doneCount / $totalCount")

            if (tasks.length() == 0) {
                views.setViewVisibility(R.id.empty_tasks_view, View.VISIBLE)
                views.setTextViewText(
                    R.id.empty_tasks_view,
                    if (isAr) "لا توجد مهام مجدولة اليوم ✨" else "No tasks scheduled today ✨"
                )
                for (r in rowIds) views.setViewVisibility(r, View.GONE)
            } else {
                views.setViewVisibility(R.id.empty_tasks_view, View.GONE)
                bindTaskListRows(
                    context = context,
                    views = views,
                    widgetId = widgetId,
                    dateKey = dateKey,
                    isAr = isAr,
                    tasks = tasks,
                    rowIds = rowIds,
                    titleIds = titleIds,
                    timeIds = timeIds,
                    checkIds = checkIds,
                    requestCodeBase = 2000
                )
            }
        } catch (_: Exception) {
            views.setViewVisibility(R.id.empty_tasks_view, View.VISIBLE)
            for (r in rowIds) views.setViewVisibility(r, View.GONE)
        }

        manager.updateAppWidget(widgetId, views)
    }

    // Widget 2: Compact Quick-Check (2x2)
    fun renderCompactWidget(context: Context, manager: AppWidgetManager, widgetId: Int) {
        val views = RemoteViews(context.packageName, R.layout.meeqaf_compact_widget)
        views.setOnClickPendingIntent(R.id.compact_root, openAppPendingIntent(context, 400))

        val prefs = context.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_WIDGET_DATA, null)
        if (raw.isNullOrEmpty()) {
            views.setOnClickPendingIntent(R.id.compact_done_btn, openAppPendingIntent(context, 401))
            manager.updateAppWidget(widgetId, views)
            return
        }

        try {
            val root = JSONObject(raw)
            val isAr = root.optBoolean("isArabic", true)
            val dateKey = root.optString("dateKey", "")
            val nextPrayerName = root.optString("nextPrayerName", "")
            val nextPrayerTime = root.optString("nextPrayerTime", "")
            val tasks = root.optJSONArray("tasks") ?: JSONArray()

            views.setTextViewText(
                R.id.compact_prayer_pill,
                if (nextPrayerName.isNotEmpty()) "🕌 $nextPrayerName · $nextPrayerTime"
                else (if (isAr) "🕌 ميقاف" else "🕌 Meeqaf")
            )

            var activeTask: JSONObject? = null
            for (i in 0 until tasks.length()) {
                val item = tasks.optJSONObject(i) ?: continue
                if (item.optString("status", "pending") == "pending") {
                    activeTask = item
                    break
                }
            }

            if (activeTask != null) {
                val taskId = activeTask.optString("id", "")
                val title = activeTask.optString("title", "")
                val time = activeTask.optString("time", "")
                views.setTextViewText(R.id.compact_task_title, title)
                views.setTextViewText(R.id.compact_task_time, time)
                views.setTextViewText(
                    R.id.compact_done_btn,
                    if (isAr) "تم الإنجاز ✓" else "Mark Done ✓"
                )
                views.setOnClickPendingIntent(
                    R.id.compact_done_btn,
                    togglePendingIntent(context, dateKey, taskId, 5000 + widgetId)
                )
            } else {
                views.setTextViewText(
                    R.id.compact_task_title,
                    if (isAr) "أنجزت مهامك! 🎉" else "All tasks done! 🎉"
                )
                views.setTextViewText(R.id.compact_task_time, root.optString("dateLabel", ""))
                views.setTextViewText(
                    R.id.compact_done_btn,
                    if (isAr) "فتح ميقاف" else "Open Meeqaf"
                )
                views.setOnClickPendingIntent(R.id.compact_done_btn, openAppPendingIntent(context, 402))
            }
        } catch (_: Exception) {
            views.setOnClickPendingIntent(R.id.compact_done_btn, openAppPendingIntent(context, 403))
        }

        manager.updateAppWidget(widgetId, views)
    }

    // Widget 3: Prayer Times Only (4x1)
    fun renderPrayersWidget(context: Context, manager: AppWidgetManager, widgetId: Int) {
        val views = RemoteViews(context.packageName, R.layout.meeqaf_prayers_widget)
        views.setOnClickPendingIntent(R.id.prayers_root, openAppPendingIntent(context, 600))
        views.setOnClickPendingIntent(R.id.prayers_refresh_btn, refreshPendingIntent(context))

        val prefs = context.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_WIDGET_DATA, null)
        if (raw.isNullOrEmpty()) {
            manager.updateAppWidget(widgetId, views)
            return
        }

        val boxIds = intArrayOf(
            R.id.prayer_box_0, R.id.prayer_box_1, R.id.prayer_box_2, R.id.prayer_box_3, R.id.prayer_box_4
        )
        val nameIds = intArrayOf(
            R.id.prayer_name_0, R.id.prayer_name_1, R.id.prayer_name_2, R.id.prayer_name_3, R.id.prayer_name_4
        )
        val timeIds = intArrayOf(
            R.id.prayer_time_0, R.id.prayer_time_1, R.id.prayer_time_2, R.id.prayer_time_3, R.id.prayer_time_4
        )

        try {
            val root = JSONObject(raw)
            val isAr = root.optBoolean("isArabic", true)
            val dateLabel = root.optString("dateLabel", "")
            val prayers = root.optJSONArray("prayers") ?: JSONArray()

            views.setTextViewText(
                R.id.prayers_title,
                if (isAr) "🕌 مواقيت الصلاة" else "🕌 Prayer Times"
            )
            views.setTextViewText(R.id.prayers_date, dateLabel)

            val primaryColor = colorOf(context, R.color.meeqaf_widget_text_primary)
            val secondaryColor = colorOf(context, R.color.meeqaf_widget_text_secondary)
            val activeTextColor = colorOf(context, R.color.meeqaf_widget_accent_gold_pill_text)
            val activeAccentColor = colorOf(context, R.color.meeqaf_widget_accent_gold)

            for (i in 0 until 5) {
                if (i < prayers.length()) {
                    val p = prayers.getJSONObject(i)
                    val pName = p.optString("name", "")
                    val pTime = p.optString("time", "--:--")
                    val isNext = p.optBoolean("isNext", false)

                    views.setTextViewText(nameIds[i], pName)
                    views.setTextViewText(timeIds[i], pTime)
                    views.setInt(
                        boxIds[i],
                        "setBackgroundResource",
                        if (isNext) R.drawable.meeqaf_widget_prayer_active
                        else R.drawable.meeqaf_widget_row_bg
                    )
                    views.setTextColor(nameIds[i], if (isNext) activeAccentColor else secondaryColor)
                    views.setTextColor(timeIds[i], if (isNext) activeTextColor else primaryColor)
                }
            }
        } catch (_: Exception) {
        }

        manager.updateAppWidget(widgetId, views)
    }

    // Widget 4: Today Progress & Stats (2x2)
    fun renderProgressWidget(context: Context, manager: AppWidgetManager, widgetId: Int) {
        val views = RemoteViews(context.packageName, R.layout.meeqaf_progress_widget)
        views.setOnClickPendingIntent(R.id.progress_root, openAppPendingIntent(context, 700))
        views.setOnClickPendingIntent(R.id.progress_refresh_btn, refreshPendingIntent(context))

        val prefs = context.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_WIDGET_DATA, null)
        if (raw.isNullOrEmpty()) {
            manager.updateAppWidget(widgetId, views)
            return
        }

        try {
            val root = JSONObject(raw)
            val isAr = root.optBoolean("isArabic", true)
            val doneCount = root.optInt("completedCount", 0)
            val totalCount = root.optInt("totalCount", 0)
            val overdueCount = root.optInt("overdueCount", 0)
            val nextPrayerName = root.optString("nextPrayerName", "")
            val nextPrayerTime = root.optString("nextPrayerTime", "")

            val pct = if (totalCount > 0) ((doneCount * 100) / totalCount).coerceIn(0, 100) else 0
            val remaining = (totalCount - doneCount).coerceAtLeast(0)

            views.setTextViewText(R.id.progress_title, if (isAr) "إنجاز اليوم" else "Today's Progress")
            views.setTextViewText(R.id.progress_percent_text, "$pct%")
            views.setTextViewText(R.id.progress_ratio_text, "$doneCount / $totalCount")
            views.setProgressBar(R.id.progress_bar, 100, pct, false)

            val statusMsg = when {
                totalCount == 0 -> if (isAr) "لا توجد مهام اليوم" else "No tasks today"
                remaining == 0 -> if (isAr) "يوم مكتمل بالكامل 🎉" else "All tasks complete 🎉"
                overdueCount > 0 -> if (isAr) "متأخرة: $overdueCount · متبقية: $remaining" else "Overdue: $overdueCount · Left: $remaining"
                else -> if (isAr) "متبقي $remaining مهام لإنجازها" else "$remaining tasks remaining"
            }
            views.setTextViewText(R.id.progress_status_text, statusMsg)
            views.setTextColor(
                R.id.progress_status_text,
                if (overdueCount > 0 && remaining > 0) colorOf(context, R.color.meeqaf_widget_accent_gold)
                else colorOf(context, R.color.meeqaf_widget_text_muted)
            )
            views.setTextViewText(
                R.id.progress_prayer_pill,
                if (nextPrayerName.isNotEmpty()) "🕌 $nextPrayerName · $nextPrayerTime"
                else (if (isAr) "🕌 ميقاف" else "🕌 Meeqaf")
            )
        } catch (_: Exception) {
        }

        manager.updateAppWidget(widgetId, views)
    }

    // Widget 5: Full Daily Agenda (4x3, up to 6 interactive tasks)
    fun renderAgendaWidget(context: Context, manager: AppWidgetManager, widgetId: Int) {
        val views = RemoteViews(context.packageName, R.layout.meeqaf_agenda_widget)
        views.setOnClickPendingIntent(R.id.agenda_header, openAppPendingIntent(context, 800))
        views.setOnClickPendingIntent(R.id.agenda_refresh_btn, refreshPendingIntent(context))

        val prefs = context.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_WIDGET_DATA, null)

        val rowIds = intArrayOf(
            R.id.agenda_row_0, R.id.agenda_row_1, R.id.agenda_row_2,
            R.id.agenda_row_3, R.id.agenda_row_4, R.id.agenda_row_5
        )
        val titleIds = intArrayOf(
            R.id.agenda_title_0, R.id.agenda_title_1, R.id.agenda_title_2,
            R.id.agenda_title_3, R.id.agenda_title_4, R.id.agenda_title_5
        )
        val timeIds = intArrayOf(
            R.id.agenda_time_0, R.id.agenda_time_1, R.id.agenda_time_2,
            R.id.agenda_time_3, R.id.agenda_time_4, R.id.agenda_time_5
        )
        val checkIds = intArrayOf(
            R.id.agenda_check_0, R.id.agenda_check_1, R.id.agenda_check_2,
            R.id.agenda_check_3, R.id.agenda_check_4, R.id.agenda_check_5
        )

        if (raw.isNullOrEmpty()) {
            views.setViewVisibility(R.id.agenda_empty_view, View.VISIBLE)
            for (r in rowIds) views.setViewVisibility(r, View.GONE)
            manager.updateAppWidget(widgetId, views)
            return
        }

        try {
            val root = JSONObject(raw)
            val isAr = root.optBoolean("isArabic", true)
            val dateKey = root.optString("dateKey", "")
            val dateLabel = root.optString("dateLabel", "")
            val nextPrayerName = root.optString("nextPrayerName", "")
            val nextPrayerTime = root.optString("nextPrayerTime", "")
            val doneCount = root.optInt("completedCount", 0)
            val totalCount = root.optInt("totalCount", 0)
            val tasks = root.optJSONArray("tasks") ?: JSONArray()

            views.setTextViewText(R.id.agenda_title, if (isAr) "أجندة اليوم" else "Daily Agenda")
            views.setTextViewText(
                R.id.agenda_prayer_pill,
                if (nextPrayerName.isNotEmpty()) "🕌 $nextPrayerName · $nextPrayerTime"
                else (if (isAr) "🕌 مواقيت الصلاة" else "🕌 Prayer Times")
            )
            views.setTextViewText(R.id.agenda_date_text, dateLabel)
            views.setTextViewText(R.id.agenda_progress_text, "$doneCount / $totalCount")

            if (tasks.length() == 0) {
                views.setViewVisibility(R.id.agenda_empty_view, View.VISIBLE)
                views.setTextViewText(
                    R.id.agenda_empty_view,
                    if (isAr) "لا توجد مهام مجدولة اليوم ✨" else "No tasks scheduled today ✨"
                )
                for (r in rowIds) views.setViewVisibility(r, View.GONE)
            } else {
                views.setViewVisibility(R.id.agenda_empty_view, View.GONE)
                bindTaskListRows(
                    context = context,
                    views = views,
                    widgetId = widgetId,
                    dateKey = dateKey,
                    isAr = isAr,
                    tasks = tasks,
                    rowIds = rowIds,
                    titleIds = titleIds,
                    timeIds = timeIds,
                    checkIds = checkIds,
                    requestCodeBase = 6000
                )
            }
        } catch (_: Exception) {
            views.setViewVisibility(R.id.agenda_empty_view, View.VISIBLE)
            for (r in rowIds) views.setViewVisibility(r, View.GONE)
        }

        manager.updateAppWidget(widgetId, views)
    }
}

class MeeqafTasksWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            MeeqafWidgetHelper.renderTasksWidget(context, appWidgetManager, id)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            MeeqafWidgetHelper.ACTION_TOGGLE_TASK -> {
                val dateKey = intent.getStringExtra(MeeqafWidgetHelper.EXTRA_DATE_KEY) ?: ""
                val taskId = intent.getStringExtra(MeeqafWidgetHelper.EXTRA_TASK_ID) ?: ""
                MeeqafWidgetHelper.toggleTaskCompletionFromWidget(context, dateKey, taskId)
            }
            MeeqafWidgetHelper.ACTION_REFRESH -> {
                MeeqafWidgetHelper.updateAllWidgets(context)
            }
        }
    }
}

class MeeqafCompactWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            MeeqafWidgetHelper.renderCompactWidget(context, appWidgetManager, id)
        }
    }
}

class MeeqafPrayersWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            MeeqafWidgetHelper.renderPrayersWidget(context, appWidgetManager, id)
        }
    }
}

class MeeqafProgressWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            MeeqafWidgetHelper.renderProgressWidget(context, appWidgetManager, id)
        }
    }
}

class MeeqafAgendaWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            MeeqafWidgetHelper.renderAgendaWidget(context, appWidgetManager, id)
        }
    }
}
