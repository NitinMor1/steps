import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/meal_checkin.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const int kLiveStatsNotificationId = 888;
  static const String kLiveStatsChannelId = 'live_step_tracking_channel';
  static const String kLiveStatsChannelName = 'Real-time Step & Calorie Tracker';
  static const String kMealChannelId = 'meal_checkin_reminders_channel';
  static const String kMealChannelName = 'Daily Meal & Chai Check-in';
  static const String kPrefPersistentNotificationEnabled =
      'pref_persistent_notification_enabled';
  static const String kPrefMealRemindersEnabled =
      'pref_meal_reminders_enabled';

  bool _isInitialized = false;
  MealSlot? _pendingLaunchMeal;
  final StreamController<MealSlot> _mealTapController =
      StreamController<MealSlot>.broadcast();

  Stream<MealSlot> get onMealNotificationTap => _mealTapController.stream;

  MealSlot? consumePendingLaunchMeal() {
    final slot = _pendingLaunchMeal;
    _pendingLaunchMeal = null;
    return slot;
  }

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      _initTimezone();

      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);

      await _notificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (response) {
          final slot = _parseMealPayload(response.payload);
          if (slot != null) {
            _pendingLaunchMeal = slot;
            _mealTapController.add(slot);
          }
        },
      );

      final launchDetails =
          await _notificationsPlugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        final slot =
            _parseMealPayload(launchDetails?.notificationResponse?.payload);
        if (slot != null) {
          _pendingLaunchMeal = slot;
        }
      }

      const liveChannel = AndroidNotificationChannel(
        kLiveStatsChannelId,
        kLiveStatsChannelName,
        description:
            'Shows live steps, burned calories and distance in the notification bar',
        importance: Importance.low,
        showBadge: false,
      );

      const mealChannel = AndroidNotificationChannel(
        kMealChannelId,
        kMealChannelName,
        description:
            'Scheduled Breakfast, Lunch, Tea/Coffee and Dinner 1-tap check-in reminders',
        importance: Importance.high,
        playSound: true,
      );

      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidImplementation != null) {
        await androidImplementation.createNotificationChannel(liveChannel);
        await androidImplementation.createNotificationChannel(mealChannel);
        try {
          await androidImplementation.requestNotificationsPermission();
        } catch (_) {}
      }

      _isInitialized = true;
      await scheduleDailyMealReminders();
    } catch (e) {
      debugPrint('NotificationService init error: $e');
    }
  }

  void _initTimezone() {
    tz.initializeTimeZones();
    final offset = DateTime.now().timeZoneOffset;
    if (offset.inMinutes == 330) {
      tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
      return;
    }
    for (final location in tz.timeZoneDatabase.locations.values) {
      if (location.currentTimeZone.offset == offset.inMilliseconds) {
        tz.setLocalLocation(location);
        return;
      }
    }
    tz.setLocalLocation(tz.UTC);
  }

  MealSlot? _parseMealPayload(String? payload) {
    if (payload == null || !payload.startsWith('meal:')) return null;
    return MealSlotInfo.fromKey(payload.substring(5));
  }

  /// Check if daily meal reminders are enabled (Defaults to TRUE)
  Future<bool> isMealRemindersEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(kPrefMealRemindersEnabled) ?? true;
  }

  Future<void> setMealRemindersEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kPrefMealRemindersEnabled, enabled);
    if (enabled) {
      await scheduleDailyMealReminders();
    } else {
      for (final slot in MealSlot.values) {
        await _notificationsPlugin.cancel(slot.notificationId);
      }
    }
  }

  /// Schedules 4 daily offline reminders (Breakfast, Lunch, Tea/Coffee, Dinner)
  /// that fire even when the app is closed or after device reboot.
  Future<void> scheduleDailyMealReminders() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    if (!_isInitialized) await init();
    if (!await isMealRemindersEnabled()) return;

    const mealDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        kMealChannelId,
        kMealChannelName,
        channelDescription:
            'Scheduled Breakfast, Lunch, Tea/Coffee and Dinner 1-tap check-in reminders',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
    );

    for (final slot in MealSlot.values) {
      final scheduledTime = _nextInstanceOfTime(
        slot.defaultHour,
        slot.defaultMinute,
      );
      try {
        await _notificationsPlugin.zonedSchedule(
          slot.notificationId,
          slot.promptTitle,
          slot.notificationBody,
          scheduledTime,
          mealDetails,
          payload: 'meal:${slot.key}',
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (_) {
        // Fallback to inexact schedule if exact alarm permission is restricted
        await _notificationsPlugin.zonedSchedule(
          slot.notificationId,
          slot.promptTitle,
          slot.notificationBody,
          scheduledTime,
          mealDetails,
          payload: 'meal:${slot.key}',
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
    }
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  /// Check if the persistent notification setting is enabled (Defaults to TRUE)
  Future<bool> isPersistentNotificationEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(kPrefPersistentNotificationEnabled) ?? true;
  }

  /// Toggle setting ON or OFF
  Future<void> setPersistentNotificationEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kPrefPersistentNotificationEnabled, enabled);
    if (!enabled) {
      await cancelLiveStatsNotification();
    }
  }

  /// Update the fixed notification bar with live stats
  Future<void> updateLiveStatsNotification({
    required int steps,
    required double calories,
    required double distanceKm,
    int stepGoal = 10000,
  }) async {
    final isEnabled = await isPersistentNotificationEnabled();
    if (!isEnabled) return;

    if (!_isInitialized) await init();

    final progressPercent = ((steps / stepGoal) * 100).clamp(0, 100).toInt();

    final androidDetails = AndroidNotificationDetails(
      kLiveStatsChannelId,
      kLiveStatsChannelName,
      channelDescription: 'Real-time step counter notification',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      showWhen: false,
      onlyAlertOnce: true,
      maxProgress: stepGoal,
      progress: steps > stepGoal ? stepGoal : steps,
      showProgress: true,
      subText: '$progressPercent% of daily goal',
      icon: '@mipmap/ic_launcher',
    );

    final details = NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(
      kLiveStatsNotificationId,
      '🚶 $steps Steps  •  🔥 ${calories.toStringAsFixed(0)} kcal',
      '📍 ${distanceKm.toStringAsFixed(2)} km walked today',
      details,
    );
  }

  /// Cancel the live notification when setting is turned OFF
  Future<void> cancelLiveStatsNotification() async {
    await _notificationsPlugin.cancel(kLiveStatsNotificationId);
  }
}
