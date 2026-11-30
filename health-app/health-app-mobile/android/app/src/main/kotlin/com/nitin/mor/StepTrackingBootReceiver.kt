package com.nitin.mor

import android.Manifest
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.content.ContextCompat

class StepTrackingBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != Intent.ACTION_BOOT_COMPLETED &&
            intent?.action != Intent.ACTION_MY_PACKAGE_REPLACED
        ) return

        val prefs = context.getSharedPreferences("step_counter_service", Context.MODE_PRIVATE)
        if (!prefs.getBoolean("tracking_enabled", false)) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
            context.checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) != PackageManager.PERMISSION_GRANTED
        ) return

        ContextCompat.startForegroundService(
            context,
            Intent(context, StepCounterForegroundService::class.java)
                .setAction(StepCounterForegroundService.ACTION_START)
                .putExtra("baseUrl", prefs.getString("base_url", "")),
        )
    }
}
