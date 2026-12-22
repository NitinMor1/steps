package com.nitin.mor

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors

class MealCheckinNotificationReceiver : BroadcastReceiver() {
    data class MealOptionSpec(
        val id: String,
        val title: String,
        val subtitle: String,
        val approxCalories: Int,
        val isSkipped: Boolean = false,
    )

    data class MealSlotSpec(
        val key: String,
        val shortLabel: String,
        val promptTitle: String,
        val notificationId: Int,
        val defaultHour: Int,
        val defaultMinute: Int,
        val options: List<MealOptionSpec>,
    )

    companion object {
        const val ACTION_SHOW_MEAL_REMINDER = "com.nitin.mor.action.SHOW_MEAL_REMINDER"
        const val ACTION_SELECT_MEAL_OPTION = "com.nitin.mor.action.SELECT_MEAL_OPTION"
        const val ACTION_MEAL_NOTIF_DISMISSED = "com.nitin.mor.action.MEAL_NOTIF_DISMISSED"
        const val ACTION_HOURLY_MEAL_NUDGE = "com.nitin.mor.action.HOURLY_MEAL_NUDGE"
        const val ACTION_MIDNIGHT_CLEANUP = "com.nitin.mor.action.MIDNIGHT_MEAL_CLEANUP"
        const val ACTION_MEAL_CHECKIN_UPDATED = "com.nitin.mor.action.MEAL_CHECKIN_UPDATED"

        private const val MEAL_CHANNEL_ID = "meal_checkin_reminders_channel"
        private const val MEAL_CHANNEL_NAME = "Daily Meal & Chai Check-in"
        private const val CONFIRM_CHANNEL_ID = "meal_checkin_confirm_channel"
        private const val CONFIRM_CHANNEL_NAME = "Meal Check-in Confirmation"
        private const val CONFIRM_NOTIF_ID = 9199
        private const val HOURLY_NUDGE_REQ_CODE = 9250
        private const val MIDNIGHT_CLEANUP_REQ_CODE = 9251

        private const val FLUTTER_PREFS = "FlutterSharedPreferences"
        private const val KEY_MEAL_CHECKINS = "flutter.daily_meal_checkins_v1"
        private const val KEY_PENDING_MEAL_SYNC = "flutter.pending_meal_checkin_sync_v1"
        private const val KEY_NATIVE_MEAL_LOGS = "flutter.meal_notif_native_logs_v1"
        private const val SERVICE_PREFS = "step_counter_service"
        private const val KEY_DISMISSED_PREFIX = "meal_dismissed_"

        private val bgExecutor = Executors.newSingleThreadExecutor()

        val slots: List<MealSlotSpec> = listOf(
            MealSlotSpec(
                key = "breakfast",
                shortLabel = "Breakfast",
                promptTitle = "Breakfast mein kya liya?",
                notificationId = 9101,
                defaultHour = 9,
                defaultMinute = 30,
                options = listOf(
                    MealOptionSpec("bf_light", "Light", "Poha / Upma / Idli", 280),
                    MealOptionSpec("bf_moderate", "Moderate", "2 Roti-Sabzi / Dalia / Oats", 450),
                    MealOptionSpec("bf_heavy", "Heavy", "Paratha / Chole-Bhature / Puri", 750),
                    MealOptionSpec("bf_protein", "Protein / Fruit", "Eggs / Sprouts / Shake", 320),
                    MealOptionSpec("bf_skipped", "Skipped", "Is baar kuch nahi khaya", 0, isSkipped = true),
                ),
            ),
            MealSlotSpec(
                key = "lunch",
                shortLabel = "Lunch",
                promptTitle = "Lunch kaisa raha?",
                notificationId = 9102,
                defaultHour = 14,
                defaultMinute = 0,
                options = listOf(
                    MealOptionSpec("ln_light", "Light", "Salad / Khichdi / 1-2 Roti", 320),
                    MealOptionSpec("ln_thali", "Ghar ka Thali", "2-3 Roti + Dal + Sabzi", 550),
                    MealOptionSpec("ln_rice", "Rice Meal", "Dal-Chawal / Rajma-Chawal", 650),
                    MealOptionSpec("ln_heavy", "Heavy / Outside", "Biryani / Fried / Fast Food", 850),
                    MealOptionSpec("ln_skipped", "Skipped", "Is baar kuch nahi khaya", 0, isSkipped = true),
                ),
            ),
            MealSlotSpec(
                key = "tea_coffee",
                shortLabel = "Tea/Coffee",
                promptTitle = "Aaj kitni Chai / Coffee li?",
                notificationId = 9103,
                defaultHour = 17,
                defaultMinute = 30,
                options = listOf(
                    MealOptionSpec("tc_none", "None (0 cups)", "Aaj chai ya coffee nahi li", 0, isSkipped = true),
                    MealOptionSpec("tc_no_sugar", "1-2 cups (No Sugar)", "Bina cheeni ki chai / black coffee", 40),
                    MealOptionSpec("tc_sugar", "1-2 cups (With Sugar)", "Cheeni aur doodh ke saath", 120),
                    MealOptionSpec("tc_heavy", "3+ cups / Snacks", "Chai + biscuits / namkeen / samosa", 280),
                ),
            ),
            MealSlotSpec(
                key = "dinner",
                shortLabel = "Dinner",
                promptTitle = "Dinner mein kya khaya?",
                notificationId = 9104,
                defaultHour = 21,
                defaultMinute = 30,
                options = listOf(
                    MealOptionSpec("dn_light", "Light", "Soup / Khichdi / 1-2 Roti", 300),
                    MealOptionSpec("dn_thali", "Ghar ka Thali", "2-3 Roti + Dal + Sabzi", 520),
                    MealOptionSpec("dn_rice", "Rice / Comfort", "Dal-Chawal / Pulao / Curd Rice", 620),
                    MealOptionSpec("dn_heavy", "Heavy / Outside", "Paneer / Biryani / Fast Food", 880),
                    MealOptionSpec("dn_skipped", "Skipped", "Raat ko kuch nahi khaya", 0, isSkipped = true),
                ),
            ),
        )

        fun findSlot(key: String?): MealSlotSpec? = slots.firstOrNull { it.key == key }

        fun findOption(slot: MealSlotSpec, optionId: String?): MealOptionSpec? =
            slot.options.firstOrNull { it.id == optionId }

        private fun todayString(): String =
            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        fun ensureChannels(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(
                NotificationChannel(
                    MEAL_CHANNEL_ID,
                    MEAL_CHANNEL_NAME,
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = "Scheduled Breakfast, Lunch, Tea/Coffee and Dinner 1-tap check-in reminders"
                    enableVibration(true)
                },
            )
            nm.createNotificationChannel(
                NotificationChannel(
                    CONFIRM_CHANNEL_ID,
                    CONFIRM_CHANNEL_NAME,
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = "Silent confirmation when a meal is logged from notification"
                    setShowBadge(false)
                },
            )
        }

        fun scheduleDailyReminders(context: Context) {
            val flutterPrefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            val enabled = flutterPrefs.getBoolean("flutter.pref_meal_reminders_enabled", true)
            if (!enabled) {
                cancelDailyReminders(context)
                return
            }

            for (slot in slots) {
                scheduleSlotForNextOccurrence(context, slot, forceTomorrow = false)
            }
            scheduleMidnightCleanup(context)
            appendNativeLog(context, "[NOTIF_SCHEDULED] 4 daily custom check-in alarms + midnight reset armed")
        }

        fun cancelDailyReminders(context: Context) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            for (slot in slots) {
                val intent = Intent(context, MealCheckinNotificationReceiver::class.java).apply {
                    action = ACTION_SHOW_MEAL_REMINDER
                    putExtra("slot", slot.key)
                }
                val pi = PendingIntent.getBroadcast(
                    context,
                    slot.notificationId,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                am.cancel(pi)
                nm.cancel(slot.notificationId)
            }
            cancelHourlyNudge(context)
        }

        fun cancelSlotNotification(context: Context, slotKey: String, dateKey: String?) {
            val slot = findSlot(slotKey) ?: return
            val today = todayString()
            if (dateKey == null || dateKey == today) {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                nm.cancel(slot.notificationId)
                clearDismissedFlag(context, today, slot.key)
            }
        }

        fun triggerMealNotification(context: Context, slotKey: String, delaySeconds: Int) {
            val slot = findSlot(slotKey) ?: return
            val today = todayString()
            if (delaySeconds <= 0) {
                showMealNotification(context, slot, today, isGentleNudge = false)
                appendNativeLog(context, "[NOTIF_SHOWN] ${slot.shortLabel} custom notification displayed")
                return
            }

            val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val intent = Intent(context, MealCheckinNotificationReceiver::class.java).apply {
                action = ACTION_SHOW_MEAL_REMINDER
                putExtra("slot", slot.key)
                putExtra("isTest", true)
            }
            val pi = PendingIntent.getBroadcast(
                context,
                slot.notificationId + 50,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val triggerAt = System.currentTimeMillis() + delaySeconds * 1000L
            setExactCompat(am, triggerAt, pi)
            appendNativeLog(context, "[NOTIF_TEST_SCHEDULED] ${slot.shortLabel} in ${delaySeconds}s")
        }

        private fun scheduleSlotForNextOccurrence(
            context: Context,
            slot: MealSlotSpec,
            forceTomorrow: Boolean,
        ) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val cal = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, slot.defaultHour)
                set(Calendar.MINUTE, slot.defaultMinute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                if (forceTomorrow || timeInMillis <= System.currentTimeMillis()) {
                    add(Calendar.DAY_OF_YEAR, 1)
                }
            }

            val intent = Intent(context, MealCheckinNotificationReceiver::class.java).apply {
                action = ACTION_SHOW_MEAL_REMINDER
                putExtra("slot", slot.key)
            }
            val pi = PendingIntent.getBroadcast(
                context,
                slot.notificationId,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            setExactCompat(am, cal.timeInMillis, pi)
        }

        private fun scheduleMidnightCleanup(context: Context) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val cal = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, 1)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 5)
                set(Calendar.MILLISECOND, 0)
            }
            val intent = Intent(context, MealCheckinNotificationReceiver::class.java).apply {
                action = ACTION_MIDNIGHT_CLEANUP
            }
            val pi = PendingIntent.getBroadcast(
                context,
                MIDNIGHT_CLEANUP_REQ_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            setExactCompat(am, cal.timeInMillis, pi)
        }

        private fun scheduleHourlyNudgeIfToday(context: Context) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val triggerAt = System.currentTimeMillis() + 60L * 60L * 1000L // +1 hour

            // Only schedule if +1 hour is still on the same calendar day (before 23:59)
            val endOfDay = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 23)
                set(Calendar.MINUTE, 59)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }.timeInMillis
            if (triggerAt > endOfDay) return

            val intent = Intent(context, MealCheckinNotificationReceiver::class.java).apply {
                action = ACTION_HOURLY_MEAL_NUDGE
                putExtra("targetDate", todayString())
            }
            val pi = PendingIntent.getBroadcast(
                context,
                HOURLY_NUDGE_REQ_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            setExactCompat(am, triggerAt, pi)
        }

        private fun cancelHourlyNudge(context: Context) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val intent = Intent(context, MealCheckinNotificationReceiver::class.java).apply {
                action = ACTION_HOURLY_MEAL_NUDGE
            }
            val pi = PendingIntent.getBroadcast(
                context,
                HOURLY_NUDGE_REQ_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            am.cancel(pi)
        }

        private fun setExactCompat(am: AlarmManager, triggerAtMillis: Long, pi: PendingIntent) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !am.canScheduleExactAlarms()) {
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
                } else {
                    am.setExact(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
                }
            } catch (_: SecurityException) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
                } else {
                    am.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
                }
            }
        }

        private fun isSlotLoggedForDate(context: Context, dateKey: String, slotKey: String): Boolean {
            val flutterPrefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            val historyObj = try {
                JSONObject(flutterPrefs.getString(KEY_MEAL_CHECKINS, "{}") ?: "{}")
            } catch (_: Exception) {
                return false
            }
            val dayObj = historyObj.optJSONObject(dateKey) ?: return false
            return dayObj.optString(slotKey, "").isNotEmpty()
        }

        private fun isNotificationCurrentlyActive(context: Context, notificationId: Int): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            return nm.activeNotifications.any { it.id == notificationId }
        }

        private fun hasSlotTimePassedToday(slot: MealSlotSpec): Boolean {
            val now = Calendar.getInstance()
            val slotCal = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, slot.defaultHour)
                set(Calendar.MINUTE, slot.defaultMinute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            return now.timeInMillis >= slotCal.timeInMillis
        }

        private fun markDismissedFlag(context: Context, dateKey: String, slotKey: String) {
            val prefs = context.getSharedPreferences(SERVICE_PREFS, Context.MODE_PRIVATE)
            prefs.edit().putBoolean("${KEY_DISMISSED_PREFIX}${dateKey}_$slotKey", true).apply()
        }

        private fun clearDismissedFlag(context: Context, dateKey: String, slotKey: String) {
            val prefs = context.getSharedPreferences(SERVICE_PREFS, Context.MODE_PRIVATE)
            prefs.edit().remove("${KEY_DISMISSED_PREFIX}${dateKey}_$slotKey").apply()
        }

        private fun wasDismissedToday(context: Context, dateKey: String, slotKey: String): Boolean {
            val prefs = context.getSharedPreferences(SERVICE_PREFS, Context.MODE_PRIVATE)
            return prefs.getBoolean("${KEY_DISMISSED_PREFIX}${dateKey}_$slotKey", false)
        }

        fun showMealNotification(
            context: Context,
            slot: MealSlotSpec,
            targetDate: String,
            isGentleNudge: Boolean = false,
        ) {
            ensureChannels(context)
            val pkg = context.packageName
            val subtitleText = if (isGentleNudge) {
                "Reminder: ${slot.shortLabel} abhi tak log nahi hua • 1-tap choose karo"
            } else {
                "${slot.options.size} options • Bina app khole 1-tap log karo"
            }

            val collapsed = RemoteViews(pkg, R.layout.notif_meal_collapsed).apply {
                setTextViewText(R.id.notif_collapsed_title, slot.promptTitle)
                setTextViewText(R.id.notif_collapsed_subtitle, subtitleText)
            }

            val expanded = RemoteViews(pkg, R.layout.notif_meal_expanded).apply {
                setTextViewText(R.id.notif_expanded_title, slot.promptTitle)
            }

            val rowIds = intArrayOf(
                R.id.option_row_1,
                R.id.option_row_2,
                R.id.option_row_3,
                R.id.option_row_4,
                R.id.option_row_5,
            )
            val titleIds = intArrayOf(
                R.id.option_title_1,
                R.id.option_title_2,
                R.id.option_title_3,
                R.id.option_title_4,
                R.id.option_title_5,
            )
            val subIds = intArrayOf(
                R.id.option_sub_1,
                R.id.option_sub_2,
                R.id.option_sub_3,
                R.id.option_sub_4,
                R.id.option_sub_5,
            )
            val kcalIds = intArrayOf(
                R.id.option_kcal_1,
                R.id.option_kcal_2,
                R.id.option_kcal_3,
                R.id.option_kcal_4,
                R.id.option_kcal_5,
            )

            for (i in rowIds.indices) {
                if (i >= slot.options.size) {
                    expanded.setViewVisibility(rowIds[i], View.GONE)
                    continue
                }
                val opt = slot.options[i]
                expanded.setViewVisibility(rowIds[i], View.VISIBLE)
                expanded.setTextViewText(titleIds[i], opt.title)
                expanded.setTextViewText(subIds[i], opt.subtitle)
                expanded.setTextViewText(
                    kcalIds[i],
                    if (opt.isSkipped) "0 kcal" else "~${opt.approxCalories} kcal",
                )
                expanded.setTextColor(
                    kcalIds[i],
                    Color.parseColor(if (opt.isSkipped) "#7D8C83" else "#F5A623"),
                )

                val selectIntent = Intent(context, MealCheckinNotificationReceiver::class.java).apply {
                    action = ACTION_SELECT_MEAL_OPTION
                    putExtra("slot", slot.key)
                    putExtra("optionId", opt.id)
                    putExtra("targetDate", targetDate)
                }
                val pi = PendingIntent.getBroadcast(
                    context,
                    slot.notificationId * 10 + i,
                    selectIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                expanded.setOnClickPendingIntent(rowIds[i], pi)
            }

            // Detect if the user clears/swipes away the notification without logging
            val deleteIntent = Intent(context, MealCheckinNotificationReceiver::class.java).apply {
                action = ACTION_MEAL_NOTIF_DISMISSED
                putExtra("slot", slot.key)
                putExtra("targetDate", targetDate)
            }
            val deletePi = PendingIntent.getBroadcast(
                context,
                slot.notificationId + 200,
                deleteIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            val notification = NotificationCompat.Builder(context, MEAL_CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(slot.promptTitle)
                .setContentText(subtitleText)
                .setSubText(if (isGentleNudge) "Gentle Reminder" else "1-Tap Check-in")
                .setStyle(NotificationCompat.DecoratedCustomViewStyle())
                .setCustomContentView(collapsed)
                .setCustomBigContentView(expanded)
                .setDeleteIntent(deletePi)
                .setOngoing(true)
                .setPriority(if (isGentleNudge) NotificationCompat.PRIORITY_DEFAULT else NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setAutoCancel(false)
                .setOnlyAlertOnce(isGentleNudge)
                .build()

            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(slot.notificationId, notification)
        }

        private fun appendNativeLog(context: Context, message: String) {
            try {
                val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
                val ts = SimpleDateFormat("MM-dd HH:mm:ss", Locale.US).format(Date())
                val arr = try {
                    JSONArray(prefs.getString(KEY_NATIVE_MEAL_LOGS, "[]") ?: "[]")
                } catch (_: Exception) {
                    JSONArray()
                }
                arr.put("$ts $message")
                val trimmed = JSONArray()
                val start = (arr.length() - 60).coerceAtLeast(0)
                for (i in start until arr.length()) {
                    trimmed.put(arr.getString(i))
                }
                prefs.edit().putString(KEY_NATIVE_MEAL_LOGS, trimmed.toString()).commit()
            } catch (_: Exception) {
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        when (action) {
            ACTION_SHOW_MEAL_REMINDER -> {
                val slotKey = intent.getStringExtra("slot") ?: return
                val slot = findSlot(slotKey) ?: return
                val isTest = intent.getBooleanExtra("isTest", false)
                val today = todayString()

                if (!isTest) {
                    scheduleSlotForNextOccurrence(context, slot, forceTomorrow = true)
                    if (isSlotLoggedForDate(context, today, slot.key)) {
                        appendNativeLog(context, "[NOTIF_SKIP] ${slot.shortLabel} already logged today")
                        return
                    }
                    if (isNotificationCurrentlyActive(context, slot.notificationId)) {
                        appendNativeLog(context, "[NOTIF_KEEP] ${slot.shortLabel} already visible in shade")
                        return
                    }
                }

                clearDismissedFlag(context, today, slot.key)
                showMealNotification(context, slot, today, isGentleNudge = false)
                appendNativeLog(context, "[NOTIF_FIRED] ${slot.shortLabel} shown (test=$isTest)")
            }

            ACTION_MEAL_NOTIF_DISMISSED -> {
                val slotKey = intent.getStringExtra("slot") ?: return
                val targetDate = intent.getStringExtra("targetDate") ?: todayString()
                val today = todayString()
                // Only schedule hourly reminders for today if the slot wasn't logged
                if (targetDate == today && !isSlotLoggedForDate(context, today, slotKey)) {
                    markDismissedFlag(context, today, slotKey)
                    scheduleHourlyNudgeIfToday(context)
                    appendNativeLog(context, "[NOTIF_CLEARED] $slotKey cleared without logging -> hourly nudge armed")
                }
            }

            ACTION_HOURLY_MEAL_NUDGE -> {
                val targetDate = intent.getStringExtra("targetDate") ?: todayString()
                val today = todayString()
                if (targetDate != today) {
                    // Day ended — do not carry over yesterday's nudges
                    return
                }

                var anyStillPendingAndCleared = false
                for (slot in slots) {
                    if (!hasSlotTimePassedToday(slot)) continue
                    if (isSlotLoggedForDate(context, today, slot.key)) {
                        clearDismissedFlag(context, today, slot.key)
                        continue
                    }
                    // If notification is still sitting in shade (not cleared), do NOT re-send
                    if (isNotificationCurrentlyActive(context, slot.notificationId)) {
                        continue
                    }
                    if (wasDismissedToday(context, today, slot.key)) {
                        showMealNotification(context, slot, today, isGentleNudge = true)
                        anyStillPendingAndCleared = true
                        appendNativeLog(context, "[HOURLY_NUDGE] Re-showed cleared unlogged ${slot.shortLabel}")
                    }
                }

                if (anyStillPendingAndCleared) {
                    scheduleHourlyNudgeIfToday(context)
                }
            }

            ACTION_MIDNIGHT_CLEANUP -> {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                for (slot in slots) {
                    nm.cancel(slot.notificationId)
                }
                cancelHourlyNudge(context)
                // Clear old dismissed flags
                val prefs = context.getSharedPreferences(SERVICE_PREFS, Context.MODE_PRIVATE)
                val editor = prefs.edit()
                for (k in prefs.all.keys) {
                    if (k.startsWith(KEY_DISMISSED_PREFIX)) {
                        editor.remove(k)
                    }
                }
                editor.apply()
                scheduleMidnightCleanup(context)
                appendNativeLog(context, "[MIDNIGHT_RESET] Cleared previous day notifications for fresh new day")
            }

            ACTION_SELECT_MEAL_OPTION -> {
                val slotKey = intent.getStringExtra("slot") ?: return
                val optionId = intent.getStringExtra("optionId") ?: return
                val targetDate = intent.getStringExtra("targetDate") ?: todayString()
                val slot = findSlot(slotKey) ?: return
                val option = findOption(slot, optionId) ?: return

                val pendingResult = goAsync()
                bgExecutor.execute {
                    try {
                        handleOptionSelected(context, slot, option, targetDate)
                    } finally {
                        pendingResult.finish()
                    }
                }
            }
        }
    }

    private fun handleOptionSelected(
        context: Context,
        slot: MealSlotSpec,
        option: MealOptionSpec,
        targetDate: String,
    ) {
        val flutterPrefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        clearDismissedFlag(context, targetDate, slot.key)

        // 1. Update local meal history JSON under the exact targetDate
        val historyObj = try {
            JSONObject(flutterPrefs.getString(KEY_MEAL_CHECKINS, "{}") ?: "{}")
        } catch (_: Exception) {
            JSONObject()
        }
        val dayObj = historyObj.optJSONObject(targetDate) ?: JSONObject()
        dayObj.put(slot.key, option.id)
        historyObj.put(targetDate, dayObj)

        var eatenKcalForDay = 0
        for (s in slots) {
            val selectedId = dayObj.optString(s.key, "")
            if (selectedId.isNotEmpty()) {
                eatenKcalForDay += findOption(s, selectedId)?.approxCalories ?: 0
            }
        }

        // 2. Queue for backend sync
        val pendingObj = try {
            JSONObject(flutterPrefs.getString(KEY_PENDING_MEAL_SYNC, "{}") ?: "{}")
        } catch (_: Exception) {
            JSONObject()
        }
        val syncKey = "${targetDate}_${slot.key}"
        val payload = JSONObject()
            .put("date", targetDate)
            .put("slot", slot.key)
            .put("optionId", option.id)
            .put("optionTitle", option.title)
            .put("approxCalories", option.approxCalories)
            .put("isSkipped", option.isSkipped)
        pendingObj.put(syncKey, payload)

        flutterPrefs.edit()
            .putString(KEY_MEAL_CHECKINS, historyObj.toString())
            .putString(KEY_PENDING_MEAL_SYNC, pendingObj.toString())
            .commit()

        appendNativeLog(
            context,
            "[notif_bg_ui] Saved $targetDate ${slot.shortLabel}=${option.title} (${option.approxCalories} kcal)",
        )

        // 3. Try immediate backend DB sync
        val synced = syncPendingToBackend(context, flutterPrefs)

        // 4. Dismiss the prompt notification and show silent confirmation
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(slot.notificationId)
        ensureChannels(context)
        val confirmNotif = NotificationCompat.Builder(context, CONFIRM_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("✓ ${slot.shortLabel} logged: ${option.title}")
            .setContentText(
                "~${option.approxCalories} kcal • Day total: $eatenKcalForDay kcal" +
                    if (synced) " • Saved to DB" else " • Saved locally",
            )
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOnlyAlertOnce(true)
            .setAutoCancel(true)
            .setTimeoutAfter(6000)
            .build()
        nm.notify(CONFIRM_NOTIF_ID, confirmNotif)

        // 5. Notify Flutter UI if app is alive
        context.sendBroadcast(Intent(ACTION_MEAL_CHECKIN_UPDATED).setPackage(context.packageName))
    }

    private fun syncPendingToBackend(
        context: Context,
        flutterPrefs: android.content.SharedPreferences,
    ): Boolean {
        val servicePrefs = context.getSharedPreferences(SERVICE_PREFS, Context.MODE_PRIVATE)
        val baseUrl = servicePrefs.getString("base_url", null) ?: return false
        var accessToken = servicePrefs.getString("access_token_enc", null)
            ?.let { decryptToken(it) } ?: return false
        val refreshToken = servicePrefs.getString("refresh_token_enc", null)
            ?.let { decryptToken(it) }

        val pendingObj = try {
            JSONObject(flutterPrefs.getString(KEY_PENDING_MEAL_SYNC, "{}") ?: "{}")
        } catch (_: Exception) {
            return true
        }
        if (pendingObj.length() == 0) return true

        val keys = mutableListOf<String>()
        val iter = pendingObj.keys()
        while (iter.hasNext()) keys.add(iter.next())

        var allSynced = true
        for (key in keys) {
            val item = pendingObj.optJSONObject(key) ?: continue
            try {
                var res = postJson("$baseUrl/activity/meal-checkin", accessToken, item)
                if (res.first == 401 && !refreshToken.isNullOrBlank()) {
                    val refreshRes = postJson(
                        "$baseUrl/auth/refresh",
                        null,
                        JSONObject().put("refreshToken", refreshToken),
                    )
                    if (refreshRes.first in 200..299) {
                        val root = JSONObject(refreshRes.second)
                        val data = root.optJSONObject("data") ?: root
                        val newAccess = data.optString("accessToken")
                        val newRefresh = data.optString("refreshToken", refreshToken)
                        if (newAccess.isNotBlank()) {
                            encryptToken(newAccess)?.let {
                                servicePrefs.edit().putString("access_token_enc", it).apply()
                            }
                            encryptToken(newRefresh)?.let {
                                servicePrefs.edit().putString("refresh_token_enc", it).apply()
                            }
                            servicePrefs.edit().putBoolean("tokens_updated_by_native", true).apply()
                            accessToken = newAccess
                            res = postJson("$baseUrl/activity/meal-checkin", accessToken, item)
                        }
                    }
                }
                if (res.first in 200..299) {
                    pendingObj.remove(key)
                    appendNativeLog(context, "[DB_SYNC_OK] ${item.optString("date")} ${item.optString("slot")}=${item.optString("optionId")}")
                } else {
                    allSynced = false
                    appendNativeLog(context, "[DB_SYNC_ERR] HTTP ${res.first} for ${item.optString("slot")}")
                }
            } catch (e: Exception) {
                allSynced = false
                Log.w("MealCheckinReceiver", "Sync deferred: ${e.message}")
                appendNativeLog(context, "[DB_SYNC_DEFERRED] ${item.optString("slot")}: ${e.javaClass.simpleName}")
            }
        }

        if (pendingObj.length() == 0) {
            flutterPrefs.edit().remove(KEY_PENDING_MEAL_SYNC).commit()
        } else {
            flutterPrefs.edit().putString(KEY_PENDING_MEAL_SYNC, pendingObj.toString()).commit()
        }
        return allSynced
    }

    private fun postJson(url: String, token: String?, body: JSONObject): Pair<Int, String> {
        val conn = URL(url).openConnection() as HttpURLConnection
        return try {
            conn.requestMethod = "POST"
            conn.connectTimeout = 10000
            conn.readTimeout = 10000
            conn.doOutput = true
            conn.setRequestProperty("Content-Type", "application/json")
            if (!token.isNullOrBlank()) conn.setRequestProperty("Authorization", "Bearer $token")
            conn.outputStream.use { it.write(body.toString().toByteArray(Charsets.UTF_8)) }
            val code = conn.responseCode
            val stream = if (code in 200..299) conn.inputStream else conn.errorStream
            val text = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
            code to text
        } finally {
            conn.disconnect()
        }
    }

    private fun decryptToken(value: String): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || value.isBlank()) return null
        return try {
            val packed = android.util.Base64.decode(value, android.util.Base64.NO_WRAP)
            val iv = packed.copyOfRange(0, 12)
            val ciphertext = packed.copyOfRange(12, packed.size)
            val keyStore = java.security.KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
            val key = keyStore.getKey("health_app_step_sync", null) ?: return null
            val cipher = javax.crypto.Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(javax.crypto.Cipher.DECRYPT_MODE, key, javax.crypto.spec.GCMParameterSpec(128, iv))
            String(cipher.doFinal(ciphertext), Charsets.UTF_8)
        } catch (_: Exception) {
            null
        }
    }

    private fun encryptToken(value: String): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || value.isBlank()) return null
        return try {
            val keyStore = java.security.KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
            val key = keyStore.getKey("health_app_step_sync", null) ?: return null
            val cipher = javax.crypto.Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(javax.crypto.Cipher.ENCRYPT_MODE, key)
            val encrypted = cipher.doFinal(value.toByteArray(Charsets.UTF_8))
            android.util.Base64.encodeToString(cipher.iv + encrypted, android.util.Base64.NO_WRAP)
        } catch (_: Exception) {
            null
        }
    }
}
