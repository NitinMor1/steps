package com.nitin.mor

import android.Manifest
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.content.ContextCompat

class StepTrackingBootReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_RESTART_STEP_SERVICE = "com.nitin.mor.action.RESTART_STEP_SERVICE"
    }

    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED &&
            action != Intent.ACTION_MY_PACKAGE_REPLACED &&
            action != "android.intent.action.QUICKBOOT_POWERON" &&
            action != "com.htc.intent.action.QUICKBOOT_POWERON" &&
            action != ACTION_RESTART_STEP_SERVICE
        ) return

        val prefs = context.getSharedPreferences("step_counter_service", Context.MODE_PRIVATE)
        if (!prefs.getBoolean("tracking_enabled", false)) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
            context.checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) != PackageManager.PERMISSION_GRANTED
        ) return

        val isDeviceBoot = action == Intent.ACTION_BOOT_COMPLETED ||
            action == "android.intent.action.QUICKBOOT_POWERON" ||
            action == "com.htc.intent.action.QUICKBOOT_POWERON"

        if (isDeviceBoot || action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            MealCheckinNotificationReceiver.scheduleDailyReminders(context)
        }

        if (isDeviceBoot) {
            // Hardware step counter resets to 0 on device reboot.
            prefs.edit().putLong("last_raw_steps", 0L).commit()
        }

        try {
            ContextCompat.startForegroundService(
                context,
                Intent(context, StepCounterForegroundService::class.java)
                    .setAction(StepCounterForegroundService.ACTION_START)
                    .putExtra("fromBoot", isDeviceBoot)
                    .putExtra("baseUrl", prefs.getString("base_url", "")),
            )
        } catch (e: Exception) {
            android.util.Log.w("StepTrackingBootReceiver", "Could not start step service from receiver", e)
        }
    }
}
