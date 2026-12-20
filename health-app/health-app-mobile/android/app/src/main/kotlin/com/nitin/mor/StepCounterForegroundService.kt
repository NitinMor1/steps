package com.nitin.mor

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.SharedPreferences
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
import android.os.SystemClock
import android.util.Log
import androidx.core.app.NotificationCompat
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.text.NumberFormat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit
import kotlin.math.max
import kotlin.math.roundToInt

class StepCounterForegroundService : Service(), SensorEventListener {
    companion object {
        const val ACTION_START = "com.nitin.mor.action.START_STEP_TRACKING"
        const val ACTION_UPDATE_CREDENTIALS = "com.nitin.mor.action.UPDATE_STEP_CREDENTIALS"
        const val ACTION_UPDATE_BIOMETRICS = "com.nitin.mor.action.UPDATE_STEP_BIOMETRICS"
        const val ACTION_SET_GOAL = "com.nitin.mor.action.SET_STEP_GOAL"
        const val ACTION_SYNC_NOW = "com.nitin.mor.action.SYNC_STEP_NOW"
        const val ACTION_RESET_ACCOUNT = "com.nitin.mor.action.RESET_STEP_ACCOUNT"
        const val ACTION_SET_TODAY_STEPS = "com.nitin.mor.action.SET_TODAY_STEPS"
        const val ACTION_STEP_UPDATE = "com.nitin.mor.action.STEP_UPDATE"

        private const val CHANNEL_ID = "live_step_tracking_channel"
        private const val NOTIFICATION_ID = 888
        private const val PREFS = "step_counter_service"
        private const val KEY_DAILY_HISTORY = "daily_history_json"
        private const val KEY_PENDING_SYNC = "pending_sync_json"
        private val stateLock = Any()

        fun snapshot(context: Context): Map<String, Any> {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            ensureCurrentDay(prefs)
            val today = localDate()
            return mapOf(
                "todaySteps" to prefs.getInt("today_steps", 0),
                "rawSensorSteps" to prefs.getLong("last_raw_steps", -1L).toInt(),
                "date" to (prefs.getString("date", today) ?: today),
                "stepGoal" to prefs.getInt("step_goal", 10000),
                "sensorAvailable" to prefs.getBoolean("sensor_available", false),
                "sensorReady" to prefs.getBoolean("sensor_ready", false),
                "isTracking" to prefs.getBoolean("tracking", false),
            )
        }

        fun dailyHistory(context: Context): List<Map<String, Any>> {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            ensureCurrentDay(prefs)
            val historyObj = readJsonObject(prefs, KEY_DAILY_HISTORY)
            val result = mutableListOf<Map<String, Any>>()
            val keys = historyObj.keys()
            while (keys.hasNext()) {
                val dateKey = keys.next()
                val item = historyObj.optJSONObject(dateKey) ?: continue
                result.add(
                    mapOf(
                        "date" to dateKey,
                        "steps" to item.optInt("steps", 0),
                        "distanceMeters" to item.optDouble("distanceMeters", 0.0),
                        "activeCalories" to item.optDouble("activeCalories", 0.0),
                        "activeMinutes" to item.optInt("activeMinutes", 0),
                    ),
                )
            }
            return result.sortedBy { it["date"] as String }
        }

        private fun ensureCurrentDay(prefs: SharedPreferences): Pair<String, Int>? {
            synchronized(stateLock) {
                val today = localDate()
                val savedDay = prefs.getString("date", null)
                if (savedDay == null) {
                    prefs.edit().putString("date", today).commit()
                    return null
                }
                if (savedDay == today) return null

                val oldSteps = prefs.getInt("today_steps", 0).coerceAtLeast(0)
                archiveDayLocked(prefs, savedDay, oldSteps)
                if (oldSteps > 0) {
                    enqueuePendingSyncLocked(prefs, savedDay, oldSteps)
                }
                prefs.edit()
                    .putString("date", today)
                    .putInt("today_steps", 0)
                    .commit()
                return savedDay to oldSteps
            }
        }

        private fun archiveDayLocked(prefs: SharedPreferences, date: String, steps: Int) {
            val heightCm = prefs.getFloat("height_cm", 170f).toDouble()
            val weightKg = prefs.getFloat("weight_kg", 70f).toDouble()
            val distM = calculateDistanceMeters(steps, heightCm)
            val cal = calculateActiveCalories(distM / 1000.0, weightKg)
            val activeMins = (steps / 100.0).roundToInt()

            val historyObj = readJsonObject(prefs, KEY_DAILY_HISTORY)
            val existing = historyObj.optJSONObject(date)
            val bestSteps = max(existing?.optInt("steps", 0) ?: 0, steps)
            val entry = JSONObject()
                .put("date", date)
                .put("steps", bestSteps)
                .put("distanceMeters", calculateDistanceMeters(bestSteps, heightCm))
                .put("activeCalories", calculateActiveCalories(calculateDistanceMeters(bestSteps, heightCm) / 1000.0, weightKg))
                .put("activeMinutes", (bestSteps / 100.0).roundToInt())
            historyObj.put(date, entry)

            // Keep at most 60 days in native prefs
            val sortedDates = mutableListOf<String>()
            val keys = historyObj.keys()
            while (keys.hasNext()) sortedDates.add(keys.next())
            sortedDates.sort()
            while (sortedDates.size > 60) {
                historyObj.remove(sortedDates.removeAt(0))
            }

            prefs.edit().putString(KEY_DAILY_HISTORY, historyObj.toString()).commit()
        }

        private fun enqueuePendingSyncLocked(prefs: SharedPreferences, date: String, steps: Int) {
            val pending = readJsonObject(prefs, KEY_PENDING_SYNC)
            val existing = pending.optInt(date, 0)
            pending.put(date, max(existing, steps))
            prefs.edit().putString(KEY_PENDING_SYNC, pending.toString()).commit()
        }

        private fun readJsonObject(prefs: SharedPreferences, key: String): JSONObject {
            val raw = prefs.getString(key, null) ?: return JSONObject()
            return try {
                JSONObject(raw)
            } catch (_: Exception) {
                JSONObject()
            }
        }

        private fun calculateDistanceMeters(steps: Int, heightCm: Double): Double {
            if (steps <= 0) return 0.0
            val strideMeters = (heightCm * 0.415) / 100.0
            return steps * strideMeters
        }

        private fun calculateActiveCalories(distanceKm: Double, weightKg: Double): Double {
            if (distanceKm <= 0.0) return 0.0
            return distanceKm * weightKg * 0.75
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
    private var usingStepDetectorFallback = false
    private var syncTickCount = 0
    private var screenReceiver: BroadcastReceiver? = null
    private var pendingBufferedSteps = 0
    private var lastStepTimestampMs = 0L
    private var avgStepIntervalMs = 0.0
    private var isWalkingConfirmed = false
    private var accelSensor: Sensor? = null
    private var isAccelRegistered = false
    private var shakeDetectedInBurst = false
    private var burstMinAccelMag = Double.MAX_VALUE
    private var burstMaxAccelMag = 0.0
    private var burstAccelSamples = 0
    private var stepsSinceLastGaitCheck = 0

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        sensorThread = HandlerThread("health-app-step-sensor").also { it.start() }
        sensorHandler = Handler(sensorThread!!.looper)
        registerScreenWakeReceiver()
    }

    private fun registerScreenWakeReceiver() {
        if (screenReceiver != null) return
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (isRegistered) {
                    sensorManager?.flush(this@StepCounterForegroundService)
                }
                updateNotification()
                broadcastSnapshot()
            }
        }
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_USER_PRESENT)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            registerReceiver(receiver, filter)
        }
        screenReceiver = receiver
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        ensureCurrentDay(prefs)
        startForegroundCompat(buildNotification())

        when (intent?.action) {
            ACTION_START -> {
                synchronized(stateLock) {
                    val today = localDate()
                    val incomingTodaySteps = intent.getIntExtra("todaySteps", 0).coerceAtLeast(0)
                    val incomingRaw = intent.getIntExtra("lastRawSensorSteps", -1).toLong()
                    val incomingGoal = intent.getIntExtra("stepGoal", 10000).coerceAtLeast(1)
                    val incomingHeight = intent.getDoubleExtra("heightCm", 170.0).toFloat()
                    val incomingWeight = intent.getDoubleExtra("weightKg", 70.0).toFloat()

                    val editor = prefs.edit()
                        .putBoolean("tracking_enabled", true)

                    if (intent.hasExtra("heightCm")) {
                        editor.putFloat("height_cm", incomingHeight)
                    } else if (!prefs.contains("height_cm")) {
                        editor.putFloat("height_cm", 170f)
                    }
                    if (intent.hasExtra("weightKg")) {
                        editor.putFloat("weight_kg", incomingWeight)
                    } else if (!prefs.contains("weight_kg")) {
                        editor.putFloat("weight_kg", 70f)
                    }

                    if (!prefs.getBoolean("initialized", false)) {
                        val incomingDay = intent.getStringExtra("lastDay").takeUnless { it.isNullOrBlank() } ?: today
                        editor
                            .putInt("today_steps", if (incomingDay == today) incomingTodaySteps else 0)
                            .putLong("last_raw_steps", incomingRaw)
                            .putString("date", today)
                            .putInt("step_goal", incomingGoal)
                            .putBoolean("initialized", true)
                    } else {
                        val currentTodaySteps = prefs.getInt("today_steps", 0).coerceAtLeast(0)
                        if (incomingTodaySteps > currentTodaySteps) {
                            editor.putInt("today_steps", incomingTodaySteps)
                        }
                        if (intent.hasExtra("stepGoal")) {
                            editor.putInt("step_goal", incomingGoal)
                        }
                    }

                    val baseUrl = intent.getStringExtra("baseUrl").orEmpty()
                    if (baseUrl.isNotBlank()) {
                        editor.putString("base_url", baseUrl.trimEnd('/'))
                    }
                    editor.commit()
                }
                updateNotification()
                broadcastSnapshot()
                if (isRegistered) {
                    sensorManager?.flush(this)
                }
            }
            ACTION_UPDATE_BIOMETRICS -> {
                prefs.edit()
                    .putFloat("height_cm", intent.getDoubleExtra("heightCm", 170.0).toFloat())
                    .putFloat("weight_kg", intent.getDoubleExtra("weightKg", 70.0).toFloat())
                    .apply()
                updateNotification()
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
                syncExecutor.execute { syncAllPendingAndToday() }
            }
            ACTION_SET_GOAL -> {
                prefs.edit().putInt("step_goal", intent.getIntExtra("stepGoal", 10000).coerceAtLeast(1)).apply()
                updateNotification()
                broadcastSnapshot()
                if (isRegistered) {
                    sensorManager?.flush(this)
                }
            }
            ACTION_SYNC_NOW -> {
                syncExecutor.execute {
                    sensorManager?.flush(this)
                    syncAllPendingAndToday()
                }
            }
            ACTION_RESET_ACCOUNT -> {
                synchronized(stateLock) {
                    resetWalkingBurstLocked()
                    prefs.edit()
                        .putString("date", localDate())
                        .putInt("today_steps", 0)
                        .putInt("step_goal", 10000)
                        .putFloat("height_cm", 170f)
                        .putFloat("weight_kg", 70f)
                        .putBoolean("initialized", false)
                        .remove(KEY_DAILY_HISTORY)
                        .remove(KEY_PENDING_SYNC)
                        .remove("access_token_enc")
                        .remove("refresh_token_enc")
                        .commit()
                }
                updateNotification()
                broadcastSnapshot()
            }
            ACTION_SET_TODAY_STEPS -> {
                val steps = intent.getIntExtra("todaySteps", 0).coerceAtLeast(0)
                synchronized(stateLock) {
                    prefs.edit()
                        .putString("date", localDate())
                        .putInt("today_steps", steps)
                        .putBoolean("initialized", true)
                        .commit()
                }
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
        usingStepDetectorFallback = false
        if (stepSensor == null) {
            stepSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
            usingStepDetectorFallback = stepSensor != null
        }
        if (stepSensor == null) {
            prefs.edit().putBoolean("sensor_ready", true).putBoolean("sensor_available", false).putBoolean("tracking", false).apply()
            updateNotification("Step counter sensor is not available on this phone")
            broadcastSnapshot()
            return
        }

        isRegistered = sensorManager?.registerListener(
            this,
            stepSensor,
            SensorManager.SENSOR_DELAY_FASTEST,
            0,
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

    private fun startBurstAccelMonitor() {
        if (isAccelRegistered) return
        val sensor = accelSensor ?: sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER).also {
            accelSensor = it
        } ?: return
        shakeDetectedInBurst = false
        burstMinAccelMag = Double.MAX_VALUE
        burstMaxAccelMag = 0.0
        burstAccelSamples = 0
        isAccelRegistered = sensorManager?.registerListener(
            this,
            sensor,
            SensorManager.SENSOR_DELAY_UI,
            0,
            sensorHandler,
        ) == true
    }

    private fun stopBurstAccelMonitor() {
        if (!isAccelRegistered) return
        accelSensor?.let { sensorManager?.unregisterListener(this, it) }
        isAccelRegistered = false
    }

    private fun resetWalkingBurstLocked() {
        isWalkingConfirmed = false
        pendingBufferedSteps = 0
        avgStepIntervalMs = 0.0
        shakeDetectedInBurst = false
        burstMinAccelMag = Double.MAX_VALUE
        burstMaxAccelMag = 0.0
        burstAccelSamples = 0
        stepsSinceLastGaitCheck = 0
        stopBurstAccelMonitor()
    }

    /**
     * Filters out stationary hand-shaking and bike/vehicle vibrations:
     * 1. Requires realistic human walking cadence (350ms–1600ms per step).
     * 2. Rejects road bumps / hand-shaking (> 20.5 m/s²) and smooth vehicle mounts
     *    that lack a genuine walking gait swing (peak-to-valley < 1.8 m/s²).
     * 3. Requires 10+ sustained, steady-cadence steps before confirming walking,
     *    and periodically re-verifies gait so getting onto a bike mid-walk is caught.
     */
    private fun filterWalkingStepsLocked(delta: Int): Int {
        if (delta <= 0) return 0
        val now = SystemClock.elapsedRealtime()
        val elapsed = if (lastStepTimestampMs > 0L) now - lastStepTimestampMs else 0L

        if (lastStepTimestampMs > 0L && elapsed > 3500L) {
            resetWalkingBurstLocked()
        }

        // Reject sudden multi-step spikes (typical of bike/road bumps)
        if (delta >= 4 && elapsed > 0L && (elapsed.toDouble() / delta) < 380.0) {
            lastStepTimestampMs = now
            resetWalkingBurstLocked()
            return 0
        }

        // Check per-step cadence when we have a previous timestamp
        if (lastStepTimestampMs > 0L && elapsed > 0L) {
            val msPerStep = elapsed.toDouble() / delta
            if (msPerStep < 350.0) {
                lastStepTimestampMs = now
                resetWalkingBurstLocked()
                return 0
            }
            if (!isWalkingConfirmed && msPerStep > 1600.0) {
                lastStepTimestampMs = now
                resetWalkingBurstLocked()
                return 0
            }
            if (avgStepIntervalMs > 0.0 && delta == 1) {
                val ratio = msPerStep / avgStepIntervalMs
                val minRatio = if (isWalkingConfirmed) 0.38 else 0.50
                val maxRatio = if (isWalkingConfirmed) 2.5 else 2.0
                if (ratio < minRatio || ratio > maxRatio) {
                    lastStepTimestampMs = now
                    resetWalkingBurstLocked()
                    return 0
                }
            }
            avgStepIntervalMs = if (avgStepIntervalMs <= 0.0) msPerStep else (avgStepIntervalMs * 0.7 + msPerStep * 0.3)
        }

        lastStepTimestampMs = now

        if (shakeDetectedInBurst) {
            resetWalkingBurstLocked()
            return 0
        }

        if (isWalkingConfirmed) {
            stepsSinceLastGaitCheck += delta
            if (stepsSinceLastGaitCheck >= 25) {
                // Periodically re-verify gait so riding a bike after walking is filtered out
                stepsSinceLastGaitCheck = 0
                startBurstAccelMonitor()
            } else if (isAccelRegistered && burstAccelSamples >= 10) {
                val swing = burstMaxAccelMag - burstMinAccelMag
                if (swing < 1.6) {
                    resetWalkingBurstLocked()
                    return 0
                }
                stopBurstAccelMonitor()
            }
            return delta
        }

        startBurstAccelMonitor()
        pendingBufferedSteps += delta
        if (pendingBufferedSteps >= 10) {
            if (burstAccelSamples >= 8 && (burstMaxAccelMag - burstMinAccelMag) < 1.8) {
                // Vehicle/bike vibration without human stride oscillation
                resetWalkingBurstLocked()
                return 0
            }
            isWalkingConfirmed = true
            val confirmed = pendingBufferedSteps
            pendingBufferedSteps = 0
            stepsSinceLastGaitCheck = 0
            stopBurstAccelMonitor()
            return confirmed
        }

        return 0
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null || event.values.isEmpty()) return
        val sensorType = event.sensor?.type ?: return

        if (sensorType == Sensor.TYPE_ACCELEROMETER) {
            val x = event.values[0]
            val y = event.values[1]
            val z = event.values[2]
            val mag = kotlin.math.sqrt((x * x + y * y + z * z).toDouble())
            synchronized(stateLock) {
                burstAccelSamples++
                if (mag < burstMinAccelMag) burstMinAccelMag = mag
                if (mag > burstMaxAccelMag) burstMaxAccelMag = mag
                if (mag > 20.5) {
                    shakeDetectedInBurst = true
                }
            }
            return
        }

        if (sensorType != Sensor.TYPE_STEP_COUNTER && sensorType != Sensor.TYPE_STEP_DETECTOR) return

        if (sensorType == Sensor.TYPE_STEP_DETECTOR) {
            val rawDelta = event.values[0].toInt().coerceAtLeast(1)
            var rolledOverDay: Pair<String, Int>? = null
            var credited = 0
            synchronized(stateLock) {
                val today = localDate()
                val savedDay = prefs.getString("date", today) ?: today
                var todaySteps = prefs.getInt("today_steps", 0).coerceAtLeast(0)
                if (savedDay != today) {
                    archiveDayLocked(prefs, savedDay, todaySteps)
                    if (todaySteps > 0) {
                        enqueuePendingSyncLocked(prefs, savedDay, todaySteps)
                    }
                    rolledOverDay = savedDay to todaySteps
                    pendingBufferedSteps = 0
                    isWalkingConfirmed = false
                    credited = filterWalkingStepsLocked(rawDelta)
                    todaySteps = credited
                } else {
                    credited = filterWalkingStepsLocked(rawDelta)
                    todaySteps += credited
                }
                prefs.edit()
                    .putString("date", today)
                    .putInt("today_steps", todaySteps)
                    .putBoolean("initialized", true)
                    .commit()
            }
            if (rolledOverDay != null) {
                syncExecutor.execute { syncAllPendingAndToday() }
            }
            if (credited > 0 || rolledOverDay != null) {
                updateNotification()
                broadcastSnapshot()
            }
            return
        }

        val rawSteps = event.values[0].toLong().coerceAtLeast(0)

        var rolledOverDay: Pair<String, Int>? = null
        var credited = 0
        synchronized(stateLock) {
            val today = localDate()
            val savedDay = prefs.getString("date", today) ?: today
            var todaySteps = prefs.getInt("today_steps", 0).coerceAtLeast(0)
            val previousRaw = prefs.getLong("last_raw_steps", -1L)

            val rawDelta = when {
                previousRaw < 0L -> 0
                rawSteps >= previousRaw -> (rawSteps - previousRaw).toInt()
                else -> rawSteps.toInt() // Hardware counter resets on device reboot.
            }

            if (savedDay != today) {
                archiveDayLocked(prefs, savedDay, todaySteps)
                if (todaySteps > 0) {
                    enqueuePendingSyncLocked(prefs, savedDay, todaySteps)
                }
                rolledOverDay = savedDay to todaySteps
                pendingBufferedSteps = 0
                isWalkingConfirmed = false
                credited = filterWalkingStepsLocked(rawDelta)
                todaySteps = credited
            } else if (previousRaw >= 0L) {
                credited = filterWalkingStepsLocked(rawDelta)
                todaySteps += credited
            }

            prefs.edit()
                .putString("date", today)
                .putInt("today_steps", todaySteps)
                .putLong("last_raw_steps", rawSteps)
                .putBoolean("initialized", true)
                .commit()
        }

        if (rolledOverDay != null) {
            syncExecutor.execute { syncAllPendingAndToday() }
        }
        if (credited > 0 || rolledOverDay != null) {
            updateNotification()
            broadcastSnapshot()
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    private fun scheduleBackendSync() {
        if (syncTaskStarted) return
        syncTaskStarted = true
        syncExecutor.scheduleAtFixedRate(
            {
                try {
                    synchronized(stateLock) {
                        if (lastStepTimestampMs > 0L &&
                            (SystemClock.elapsedRealtime() - lastStepTimestampMs) > 3500L
                        ) {
                            resetWalkingBurstLocked()
                        }
                    }
                    val rolled = ensureCurrentDay(prefs)
                    if (rolled != null) {
                        updateNotification()
                        broadcastSnapshot()
                    }
                    if (isRegistered) {
                        sensorManager?.flush(this)
                    }
                    syncTickCount++
                    if (syncTickCount >= 8) {
                        syncTickCount = 0
                        syncAllPendingAndToday()
                    }
                } catch (e: Exception) {
                    Log.w("StepCounterService", "Periodic sync tick error", e)
                }
            },
            15,
            15,
            TimeUnit.SECONDS,
        )
    }

    private fun syncAllPendingAndToday() {
        val pendingDates: Map<String, Int>
        val todayDate: String
        val todaySteps: Int
        synchronized(stateLock) {
            ensureCurrentDay(prefs)
            val pendingObj = readJsonObject(prefs, KEY_PENDING_SYNC)
            val map = mutableMapOf<String, Int>()
            val keys = pendingObj.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                map[k] = pendingObj.optInt(k, 0)
            }
            pendingDates = map
            todayDate = prefs.getString("date", localDate()) ?: localDate()
            todaySteps = prefs.getInt("today_steps", 0).coerceAtLeast(0)
        }

        for ((date, steps) in pendingDates) {
            if (postStepSummary(date, steps)) {
                synchronized(stateLock) {
                    val pendingObj = readJsonObject(prefs, KEY_PENDING_SYNC)
                    pendingObj.remove(date)
                    prefs.edit().putString(KEY_PENDING_SYNC, pendingObj.toString()).commit()
                }
            }
        }

        postStepSummary(todayDate, todaySteps)
    }

    private fun postStepSummary(date: String, steps: Int): Boolean {
        val baseUrl = prefs.getString("base_url", null) ?: return false
        var accessToken = prefs.getString("access_token_enc", null)?.let { TokenVault.decrypt(this, it) } ?: return false
        val refreshToken = prefs.getString("refresh_token_enc", null)?.let { TokenVault.decrypt(this, it) }

        val heightCm = prefs.getFloat("height_cm", 170f).toDouble()
        val weightKg = prefs.getFloat("weight_kg", 70f).toDouble()
        val distanceMeters = calculateDistanceMeters(steps, heightCm)
        val activeCalories = calculateActiveCalories(distanceMeters / 1000.0, weightKg)
        val activeMinutes = (steps / 100.0).roundToInt()

        val payload = JSONObject()
            .put("date", date)
            .put("steps", steps)
            .put("distanceMeters", distanceMeters)
            .put("activeCalories", activeCalories)
            .put("activeMinutes", activeMinutes)

        return try {
            var response = request("$baseUrl/activity/sync", accessToken, payload)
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
                        response = request("$baseUrl/activity/sync", accessToken, payload)
                    }
                }
            }
            if (response.first !in 200..299) {
                Log.w("StepCounterService", "Step sync failed with HTTP ${response.first}")
                false
            } else {
                true
            }
        } catch (error: Exception) {
            Log.w("StepCounterService", "Step sync deferred until network is available", error)
            false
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
        ensureCurrentDay(prefs)
        val steps = prefs.getInt("today_steps", 0).coerceAtLeast(0)
        val goal = prefs.getInt("step_goal", 10000).coerceAtLeast(1)
        val heightCm = prefs.getFloat("height_cm", 170f).toDouble()
        val weightKg = prefs.getFloat("weight_kg", 70f).toDouble()
        val distKm = calculateDistanceMeters(steps, heightCm) / 1000.0
        val calories = calculateActiveCalories(distKm, weightKg).roundToInt()
        val percent = ((steps.toDouble() / goal) * 100).toInt().coerceIn(0, 100)

        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val contentIntent = launchIntent?.let {
            PendingIntent.getActivity(
                this,
                0,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        val formattedSteps = NumberFormat.getIntegerInstance(Locale.US).format(steps)
        val formattedGoal = NumberFormat.getIntegerInstance(Locale.US).format(goal)

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle(message ?: "👣 $formattedSteps steps today")
            .setContentText("$percent% of $formattedGoal goal • ${String.format(Locale.US, "%.2f", distKm)} km • $calories kcal")
            .setSubText(if (steps >= goal) "Daily goal reached!" else "Live tracking active")
            .setContentIntent(contentIntent)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .setProgress(goal, steps.coerceAtMost(goal), false)
            .build()
    }

    private fun updateNotification(message: String? = null) {
        notificationManager.notify(NOTIFICATION_ID, buildNotification(message))
    }

    private fun broadcastSnapshot() {
        sendBroadcast(Intent(ACTION_STEP_UPDATE).setPackage(packageName))
    }

    private fun scheduleServiceRestart() {
        if (!prefs.getBoolean("tracking_enabled", false)) return
        val restartIntent = Intent(this, StepTrackingBootReceiver::class.java).apply {
            action = StepTrackingBootReceiver.ACTION_RESTART_STEP_SERVICE
        }
        val pendingIntent = PendingIntent.getBroadcast(
            this,
            9001,
            restartIntent,
            PendingIntent.FLAG_ONE_SHOT or PendingIntent.FLAG_IMMUTABLE,
        )
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as? AlarmManager
        alarmManager?.setAndAllowWhileIdle(
            AlarmManager.ELAPSED_REALTIME_WAKEUP,
            SystemClock.elapsedRealtime() + 2000L,
            pendingIntent,
        )
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        // Keep tracking when the user swipes the app away from the recent-apps screen.
        scheduleServiceRestart()
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        stopBurstAccelMonitor()
        screenReceiver?.let {
            try { unregisterReceiver(it) } catch (_: IllegalArgumentException) { }
        }
        screenReceiver = null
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
