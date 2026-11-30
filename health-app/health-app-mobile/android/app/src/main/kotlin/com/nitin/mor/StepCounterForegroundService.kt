package com.nitin.mor

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit

class StepCounterForegroundService : Service(), SensorEventListener {
    companion object {
        const val ACTION_START = "com.nitin.mor.action.START_STEP_TRACKING"
        const val ACTION_UPDATE_CREDENTIALS = "com.nitin.mor.action.UPDATE_STEP_CREDENTIALS"
        const val ACTION_SET_GOAL = "com.nitin.mor.action.SET_STEP_GOAL"
        const val ACTION_STEP_UPDATE = "com.nitin.mor.action.STEP_UPDATE"

        private const val CHANNEL_ID = "live_step_tracking_channel"
        private const val NOTIFICATION_ID = 888
        private const val PREFS = "step_counter_service"

        fun snapshot(context: Context): Map<String, Any> {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val today = localDate()
            return mapOf(
                "todaySteps" to prefs.getInt("today_steps", 0),
                "rawSensorSteps" to prefs.getLong("last_raw_steps", -1L).toInt(),
                "date" to prefs.getString("date", today).orEmpty(),
                "stepGoal" to prefs.getInt("step_goal", 10000),
                "sensorAvailable" to prefs.getBoolean("sensor_available", false),
                "sensorReady" to prefs.getBoolean("sensor_ready", false),
                "isTracking" to prefs.getBoolean("tracking", false),
            )
        }

        private fun localDate(): String =
            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
    }

    private val prefs by lazy { getSharedPreferences(PREFS, Context.MODE_PRIVATE) }
    private val notificationManager by lazy {
        getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    }
    private val syncExecutor: ScheduledExecutorService = Executors.newSingleThreadScheduledExecutor()
    private var syncTaskStarted = false
    private var sensorManager: SensorManager? = null
    private var stepSensor: Sensor? = null
    private var sensorThread: HandlerThread? = null
    private var sensorHandler: Handler? = null
    private var isRegistered = false

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        sensorThread = HandlerThread("health-app-step-sensor").also { it.start() }
        sensorHandler = Handler(sensorThread!!.looper)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startForegroundCompat(buildNotification())

        when (intent?.action) {
            ACTION_START -> {
                if (!prefs.getBoolean("initialized", false)) {
                    prefs.edit()
                        .putInt("today_steps", intent.getIntExtra("todaySteps", 0).coerceAtLeast(0))
                        .putLong("last_raw_steps", intent.getIntExtra("lastRawSensorSteps", -1).toLong())
                        .putString("date", intent.getStringExtra("lastDay").takeUnless { it.isNullOrBlank() } ?: localDate())
                        .putInt("step_goal", intent.getIntExtra("stepGoal", 10000).coerceAtLeast(1))
                        .putBoolean("initialized", true)
                        .commit()
                }
                val baseUrl = intent.getStringExtra("baseUrl").orEmpty()
                if (baseUrl.isNotBlank()) prefs.edit().putString("base_url", baseUrl.trimEnd('/')).apply()
                prefs.edit().putBoolean("tracking_enabled", true).apply()
            }
            ACTION_UPDATE_CREDENTIALS -> {
                val baseUrl = intent.getStringExtra("baseUrl").orEmpty()
                if (baseUrl.isNotBlank()) prefs.edit().putString("base_url", baseUrl.trimEnd('/')).apply()
                if (intent.getBooleanExtra("clearCredentials", false)) {
                    prefs.edit().remove("access_token_enc").remove("refresh_token_enc").apply()
                } else {
                    intent.getStringExtra("accessToken")?.let { TokenVault.encrypt(this, it) }
                        ?.let { prefs.edit().putString("access_token_enc", it).apply() }
                    intent.getStringExtra("refreshToken")?.let { TokenVault.encrypt(this, it) }
                        ?.let { prefs.edit().putString("refresh_token_enc", it).apply() }
                }
                syncExecutor.execute { syncCurrentDay() }
            }
            ACTION_SET_GOAL -> {
                prefs.edit().putInt("step_goal", intent.getIntExtra("stepGoal", 10000).coerceAtLeast(1)).apply()
                updateNotification()
                broadcastSnapshot()
            }
        }

        registerStepSensor()
        scheduleBackendSync()
        return START_STICKY
    }

    private fun startForegroundCompat(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun registerStepSensor() {
        if (isRegistered) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
            checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) != PackageManager.PERMISSION_GRANTED
        ) {
            prefs.edit().putBoolean("sensor_ready", true).putBoolean("sensor_available", false).putBoolean("tracking", false).apply()
            broadcastSnapshot()
            stopSelf()
            return
        }

        stepSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        if (stepSensor == null) {
            prefs.edit().putBoolean("sensor_ready", true).putBoolean("sensor_available", false).putBoolean("tracking", false).apply()
            updateNotification("Step counter sensor is not available on this phone")
            broadcastSnapshot()
            return
        }

        isRegistered = sensorManager?.registerListener(
            this,
            stepSensor,
            SensorManager.SENSOR_DELAY_NORMAL,
            sensorHandler,
        ) == true
        prefs.edit()
            .putBoolean("sensor_ready", true)
            .putBoolean("sensor_available", isRegistered)
            .putBoolean("tracking", isRegistered)
            .apply()
        if (!isRegistered) updateNotification("Unable to start the step counter sensor")
        broadcastSnapshot()
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event?.sensor?.type != Sensor.TYPE_STEP_COUNTER || event.values.isEmpty()) return
        val rawSteps = event.values[0].toLong().coerceAtLeast(0)
        val today = localDate()
        val savedDay = prefs.getString("date", today) ?: today
        var todaySteps = prefs.getInt("today_steps", 0).coerceAtLeast(0)
        val previousRaw = prefs.getLong("last_raw_steps", -1L)

        if (savedDay != today) {
            val oldSteps = todaySteps
            syncExecutor.execute { postStepSummary(savedDay, oldSteps) }
            // Count the first new-day sensor event from the prior checkpoint. This can
            // include a step immediately before midnight if Android delayed the event.
            todaySteps = if (previousRaw >= 0L && rawSteps >= previousRaw) {
                (rawSteps - previousRaw).toInt()
            } else {
                rawSteps.toInt()
            }
        } else if (previousRaw < 0L) {
            // First use: establish a baseline; don't mistake steps from before tracking began for today's steps.
        } else if (rawSteps >= previousRaw) {
            todaySteps += (rawSteps - previousRaw).toInt()
        } else {
            // The hardware counter resets on device reboot.
            todaySteps += rawSteps.toInt()
        }

        prefs.edit()
            .putString("date", today)
            .putInt("today_steps", todaySteps)
            .putLong("last_raw_steps", rawSteps)
            .putBoolean("initialized", true)
            .commit()
        updateNotification()
        broadcastSnapshot()
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    private fun scheduleBackendSync() {
        if (syncTaskStarted) return
        syncTaskStarted = true
        syncExecutor.scheduleAtFixedRate(
            { syncCurrentDay() },
            1,
            5,
            TimeUnit.MINUTES,
        )
    }

    private fun syncCurrentDay() {
        val date = prefs.getString("date", localDate()) ?: localDate()
        val steps = prefs.getInt("today_steps", 0)
        postStepSummary(date, steps)
    }

    private fun postStepSummary(date: String, steps: Int) {
        val baseUrl = prefs.getString("base_url", null) ?: return
        var accessToken = prefs.getString("access_token_enc", null)?.let { TokenVault.decrypt(this, it) } ?: return
        val refreshToken = prefs.getString("refresh_token_enc", null)?.let { TokenVault.decrypt(this, it) }

        try {
            var response = request("$baseUrl/activity/sync", accessToken, JSONObject()
                .put("date", date)
                .put("steps", steps))
            if (response.first == 401 && !refreshToken.isNullOrBlank()) {
                val refreshResponse = request("$baseUrl/auth/refresh", null, JSONObject().put("refreshToken", refreshToken))
                if (refreshResponse.first in 200..299) {
                    val root = JSONObject(refreshResponse.second)
                    val data = root.optJSONObject("data") ?: root
                    val newAccess = data.optString("accessToken")
                    val newRefresh = data.optString("refreshToken", refreshToken)
                    if (newAccess.isNotBlank()) {
                        TokenVault.encrypt(this, newAccess)?.let {
                            prefs.edit().putString("access_token_enc", it).apply()
                        }
                        TokenVault.encrypt(this, newRefresh)?.let {
                            prefs.edit().putString("refresh_token_enc", it).apply()
                        }
                        accessToken = newAccess
                        response = request("$baseUrl/activity/sync", accessToken, JSONObject()
                            .put("date", date)
                            .put("steps", steps))
                    }
                }
            }
            if (response.first !in 200..299) {
                Log.w("StepCounterService", "Step sync failed with HTTP ${response.first}")
            }
        } catch (error: Exception) {
            Log.w("StepCounterService", "Step sync deferred until network is available", error)
        }
    }

    private fun request(url: String, token: String?, body: JSONObject): Pair<Int, String> {
        val connection = URL(url).openConnection() as HttpURLConnection
        try {
            connection.requestMethod = "POST"
            connection.connectTimeout = 12000
            connection.readTimeout = 12000
            connection.doOutput = true
            connection.setRequestProperty("Content-Type", "application/json")
            if (!token.isNullOrBlank()) connection.setRequestProperty("Authorization", "Bearer $token")
            connection.outputStream.use { it.write(body.toString().toByteArray(Charsets.UTF_8)) }
            val status = connection.responseCode
            val stream = if (status in 200..299) connection.inputStream else connection.errorStream
            val response = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
            return status to response
        } finally {
            connection.disconnect()
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notificationManager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "Real-time Step & Calorie Tracker",
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = "Shows today's step count while step tracking is active"
                    setShowBadge(false)
                },
            )
        }
    }

    private fun buildNotification(message: String? = null): Notification {
        val steps = prefs.getInt("today_steps", 0).coerceAtLeast(0)
        val goal = prefs.getInt("step_goal", 10000).coerceAtLeast(1)
        val percent = ((steps.toDouble() / goal) * 100).toInt().coerceIn(0, 100)
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle(message ?: "👣 $steps steps today")
            .setContentText("$percent% of your daily goal")
            .setSubText("Step tracking is active")
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setProgress(goal, steps.coerceAtMost(goal), false)
            .build()
    }

    private fun updateNotification(message: String? = null) {
        notificationManager.notify(NOTIFICATION_ID, buildNotification(message))
    }

    private fun broadcastSnapshot() {
        sendBroadcast(Intent(ACTION_STEP_UPDATE).setPackage(packageName))
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        // Keep tracking when the user swipes the app away from the recent-apps screen.
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        if (isRegistered) sensorManager?.unregisterListener(this)
        isRegistered = false
        sensorThread?.quitSafely()
        syncExecutor.shutdownNow()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}

private object TokenVault {
    private const val KEY_ALIAS = "health_app_step_sync"

    fun encrypt(context: Context, value: String): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || value.isBlank()) return null
        return try {
            val cipher = javax.crypto.Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(javax.crypto.Cipher.ENCRYPT_MODE, key())
            val encrypted = cipher.doFinal(value.toByteArray(Charsets.UTF_8))
            val packed = cipher.iv + encrypted
            android.util.Base64.encodeToString(packed, android.util.Base64.NO_WRAP)
        } catch (error: Exception) {
            Log.e("StepCounterService", "Could not protect sync credentials", error)
            null
        }
    }

    fun decrypt(context: Context, value: String): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || value.isBlank()) return null
        return try {
            val packed = android.util.Base64.decode(value, android.util.Base64.NO_WRAP)
            val iv = packed.copyOfRange(0, 12)
            val ciphertext = packed.copyOfRange(12, packed.size)
            val cipher = javax.crypto.Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(javax.crypto.Cipher.DECRYPT_MODE, key(), javax.crypto.spec.GCMParameterSpec(128, iv))
            String(cipher.doFinal(ciphertext), Charsets.UTF_8)
        } catch (error: Exception) {
            Log.e("StepCounterService", "Could not read protected sync credentials", error)
            null
        }
    }

    private fun key(): java.security.Key {
        val keyStore = java.security.KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (keyStore.getKey(KEY_ALIAS, null) as? java.security.Key)?.let { return it }
        val generator = javax.crypto.KeyGenerator.getInstance(
            android.security.keystore.KeyProperties.KEY_ALGORITHM_AES,
            "AndroidKeyStore",
        )
        generator.init(
            android.security.keystore.KeyGenParameterSpec.Builder(
                KEY_ALIAS,
                android.security.keystore.KeyProperties.PURPOSE_ENCRYPT or
                    android.security.keystore.KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(android.security.keystore.KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(android.security.keystore.KeyProperties.ENCRYPTION_PADDING_NONE)
                .setRandomizedEncryptionRequired(true)
                .build(),
        )
        return generator.generateKey()
    }
}
