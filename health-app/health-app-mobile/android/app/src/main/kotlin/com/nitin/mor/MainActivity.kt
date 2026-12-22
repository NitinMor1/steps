package com.nitin.mor

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val methodChannelName = "com.nitin.mor/step_tracking"
    private val eventChannelName = "com.nitin.mor/step_tracking/events"
    private val mealNotifChannelName = "com.nitin.mor/meal_checkin_notif"
    private val mealNotifEventsName = "com.nitin.mor/meal_checkin_notif/events"
    private var stepReceiver: BroadcastReceiver? = null
    private var stepEventSink: EventChannel.EventSink? = null
    private var mealReceiver: BroadcastReceiver? = null
    private var mealEventSink: EventChannel.EventSink? = null
    private var mealReceiverRegistered = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "startTracking" -> {
                            val intent = Intent(this, StepCounterForegroundService::class.java).apply {
                                action = StepCounterForegroundService.ACTION_START
                                putExtra("todaySteps", call.argument<Int>("todaySteps") ?: 0)
                                putExtra("lastRawSensorSteps", call.argument<Int>("lastRawSensorSteps") ?: -1)
                                putExtra("lastDay", call.argument<String>("lastDay") ?: "")
                                putExtra("stepGoal", call.argument<Int>("stepGoal") ?: 10000)
                                putExtra("baseUrl", call.argument<String>("baseUrl") ?: "")
                                putExtra("heightCm", call.argument<Double>("heightCm") ?: 170.0)
                                putExtra("weightKg", call.argument<Double>("weightKg") ?: 70.0)
                            }
                            ContextCompat.startForegroundService(this, intent)
                            result.success(null)
                        }
                        "updateBiometrics" -> {
                            val intent = Intent(this, StepCounterForegroundService::class.java).apply {
                                action = StepCounterForegroundService.ACTION_UPDATE_BIOMETRICS
                                putExtra("heightCm", call.argument<Double>("heightCm") ?: 170.0)
                                putExtra("weightKg", call.argument<Double>("weightKg") ?: 70.0)
                            }
                            ContextCompat.startForegroundService(this, intent)
                            result.success(null)
                        }
                        "updateCredentials" -> {
                            val intent = Intent(this, StepCounterForegroundService::class.java).apply {
                                action = StepCounterForegroundService.ACTION_UPDATE_CREDENTIALS
                                putExtra("accessToken", call.argument<String>("accessToken"))
                                putExtra("refreshToken", call.argument<String>("refreshToken"))
                                putExtra("baseUrl", call.argument<String>("baseUrl") ?: "")
                                putExtra("clearCredentials", call.argument<Boolean>("clearCredentials") ?: false)
                            }
                            ContextCompat.startForegroundService(this, intent)
                            result.success(null)
                        }
                        "setStepGoal" -> {
                            val intent = Intent(this, StepCounterForegroundService::class.java).apply {
                                action = StepCounterForegroundService.ACTION_SET_GOAL
                                putExtra("stepGoal", call.argument<Int>("stepGoal") ?: 10000)
                            }
                            ContextCompat.startForegroundService(this, intent)
                            result.success(null)
                        }
                        "getSnapshot" -> result.success(StepCounterForegroundService.snapshot(this))
                        "getDailyHistory" -> result.success(StepCounterForegroundService.dailyHistory(this))
                        "consumeRefreshedTokens" -> result.success(StepCounterForegroundService.consumeRefreshedTokens(this))
                        "getLogs" -> result.success(StepCounterForegroundService.getLogs(this))
                        "clearLogs" -> {
                            StepCounterForegroundService.clearLogs(this)
                            result.success(null)
                        }
                        "syncNow" -> {
                            val intent = Intent(this, StepCounterForegroundService::class.java).apply {
                                action = StepCounterForegroundService.ACTION_SYNC_NOW
                            }
                            ContextCompat.startForegroundService(this, intent)
                            result.success(null)
                        }
                        "resetAccount" -> {
                            val intent = Intent(this, StepCounterForegroundService::class.java).apply {
                                action = StepCounterForegroundService.ACTION_RESET_ACCOUNT
                            }
                            ContextCompat.startForegroundService(this, intent)
                            result.success(null)
                        }
                        "setTodaySteps" -> {
                            val intent = Intent(this, StepCounterForegroundService::class.java).apply {
                                action = StepCounterForegroundService.ACTION_SET_TODAY_STEPS
                                putExtra("todaySteps", call.argument<Int>("todaySteps") ?: 0)
                            }
                            ContextCompat.startForegroundService(this, intent)
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("STEP_TRACKING_ERROR", error.message, null)
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    stepEventSink = events
                    if (stepReceiver == null) stepReceiver = object : BroadcastReceiver() {
                        override fun onReceive(context: Context?, intent: Intent?) {
                            stepEventSink?.success(StepCounterForegroundService.snapshot(this@MainActivity))
                        }
                    }
                    val filter = IntentFilter(StepCounterForegroundService.ACTION_STEP_UPDATE)
                    if (stepReceiver != null && !receiverRegistered) {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            registerReceiver(stepReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
                        } else {
                            @Suppress("DEPRECATION")
                            registerReceiver(stepReceiver, filter)
                        }
                        receiverRegistered = true
                    }
                }

                override fun onCancel(arguments: Any?) {
                    stepEventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, mealNotifChannelName)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "scheduleDailyReminders" -> {
                            MealCheckinNotificationReceiver.scheduleDailyReminders(this)
                            result.success(null)
                        }
                        "cancelDailyReminders" -> {
                            MealCheckinNotificationReceiver.cancelDailyReminders(this)
                            result.success(null)
                        }
                        "cancelSlotNotification" -> {
                            val slot = call.argument<String>("slot") ?: ""
                            val dateKey = call.argument<String>("dateKey")
                            MealCheckinNotificationReceiver.cancelSlotNotification(this, slot, dateKey)
                            result.success(null)
                        }
                        "triggerMealNotification" -> {
                            val slot = call.argument<String>("slot") ?: "breakfast"
                            val delaySeconds = call.argument<Int>("delaySeconds") ?: 0
                            MealCheckinNotificationReceiver.triggerMealNotification(
                                this,
                                slot,
                                delaySeconds,
                            )
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("MEAL_NOTIF_ERROR", error.message, null)
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, mealNotifEventsName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    mealEventSink = events
                    if (mealReceiver == null) mealReceiver = object : BroadcastReceiver() {
                        override fun onReceive(context: Context?, intent: Intent?) {
                            mealEventSink?.success(true)
                        }
                    }
                    val filter = IntentFilter(MealCheckinNotificationReceiver.ACTION_MEAL_CHECKIN_UPDATED)
                    if (mealReceiver != null && !mealReceiverRegistered) {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            registerReceiver(mealReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
                        } else {
                            @Suppress("DEPRECATION")
                            registerReceiver(mealReceiver, filter)
                        }
                        mealReceiverRegistered = true
                    }
                }

                override fun onCancel(arguments: Any?) {
                    mealEventSink = null
                }
            })
    }

    override fun onDestroy() {
        if (mealReceiverRegistered) {
            mealReceiver?.let {
                try { unregisterReceiver(it) } catch (_: IllegalArgumentException) { }
            }
        }
        mealReceiverRegistered = false
        mealEventSink = null
        mealReceiver = null
        if (receiverRegistered) {
            stepReceiver?.let {
                try { unregisterReceiver(it) } catch (_: IllegalArgumentException) { }
            }
        }
        receiverRegistered = false
        stepEventSink = null
        stepReceiver = null
        super.onDestroy()
    }

    private var receiverRegistered = false
}
