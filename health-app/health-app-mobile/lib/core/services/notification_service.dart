import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/meal_checkin.dart';
import 'meal_checkin_repository.dart';

/// Top-level background entry-point invoked by Android when the user taps a
/// notification action button while the app is in background or terminated.
@pragma('vm:entry-point')
Future<void> notificationTapBackground(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.handleNotificationResponse(
    response,
    fromBackgroundIsolate: true,
  );
}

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
  static const String kMealConfirmChannelId = 'meal_checkin_confirm_channel';
  static const String kMealConfirmChannelName = 'Meal Check-in Confirmation';
  static const int kMealConfirmNotificationId = 9199;
  static const String kPrefPersistentNotificationEnabled =
      'pref_persistent_notification_enabled';
  static const String kPrefMealRemindersEnabled =
      'pref_meal_reminders_enabled';

  static const MethodChannel _mealNotifChannel =
      MethodChannel('com.nitin.mor/meal_checkin_notif');
  static const EventChannel _mealNotifEvents =
      EventChannel('com.nitin.mor/meal_checkin_notif/events');

  bool _isInitialized = false;
  StreamSubscription<dynamic>? _nativeMealUpdateSub;
  MealSlot? _pendingLaunchMeal;
  final StreamController<MealSlot> _mealTapController =
      StreamController<MealSlot>.broadcast();
  final StreamController<MealSlot> _mealCheckinUpdatedController =
      StreamController<MealSlot>.broadcast();

  Stream<MealSlot> get onMealNotificationTap => _mealTapController.stream;
  Stream<MealSlot> get onMealCheckinUpdated =>
      _mealCheckinUpdatedController.stream;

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
          unawaited(
            handleNotificationResponse(
              response,
              fromBackgroundIsolate: false,
            ),
          );
        },
        onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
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

      const mealConfirmChannel = AndroidNotificationChannel(
        kMealConfirmChannelId,
        kMealConfirmChannelName,
        description: 'Silent confirmation when a meal is logged from notification',
        importance: Importance.low,
        playSound: false,
        showBadge: false,
      );

      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidImplementation != null) {
        await androidImplementation.createNotificationChannel(liveChannel);
        await androidImplementation.createNotificationChannel(mealChannel);
        await androidImplementation.createNotificationChannel(mealConfirmChannel);
        try {
          await androidImplementation.requestNotificationsPermission();
        } catch (_) {}
      }

      _isInitialized = true;
      if (defaultTargetPlatform == TargetPlatform.android) {
        _nativeMealUpdateSub ??= _mealNotifEvents
            .receiveBroadcastStream()
            .listen((_) {
          _mealCheckinUpdatedController.add(MealSlot.breakfast);
        }, onError: (_) {});
      }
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
      if (defaultTargetPlatform == TargetPlatform.android) {
        try {
          await _mealNotifChannel.invokeMethod<void>('cancelDailyReminders');
        } catch (_) {}
      }
      for (final slot in MealSlot.values) {
        await _notificationsPlugin.cancel(slot.notificationId);
      }
    }
  }

  static Future<void> handleNotificationResponse(
    NotificationResponse response, {
    required bool fromBackgroundIsolate,
  }) async {
    final actionId = response.actionId;
    if (actionId != null && actionId.startsWith('meal_opt:')) {
      final parts = actionId.split(':');
      if (parts.length == 3) {
        final slot = MealSlotInfo.fromKey(parts[1]);
        final option =
            slot != null ? MealCheckinCatalog.findOption(slot, parts[2]) : null;
        if (slot != null && option != null) {
          await MealCheckinRepository.saveLocalAndEnqueue(
            slot,
            option,
            source: fromBackgroundIsolate ? 'notif_bg' : 'notif_fg',
          );
          await MealCheckinRepository.syncPendingToBackend();
          final todayKcal = await MealCheckinRepository.getTodayEatenCalories();
          await _showQuickLoggedConfirmation(slot, option, todayKcal);
          if (!fromBackgroundIsolate) {
            NotificationService()._mealCheckinUpdatedController.add(slot);
          }
          return;
        }
      }
    }

    final slot = NotificationService()._parseMealPayload(response.payload);
    if (slot != null && !fromBackgroundIsolate) {
      NotificationService()._pendingLaunchMeal = slot;
      NotificationService()._mealTapController.add(slot);
    }
  }

  static Future<void> _showQuickLoggedConfirmation(
    MealSlot slot,
    MealOption option,
    int todayEatenKcal,
  ) async {
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      await plugin.initialize(
        const InitializationSettings(android: androidSettings),
      );

      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          kMealConfirmChannelId,
          kMealConfirmChannelName,
          channelDescription:
              'Silent confirmation when a meal is logged from notification',
          importance: Importance.low,
          priority: Priority.low,
          onlyAlertOnce: true,
          autoCancel: true,
          timeoutAfter: 6000,
          icon: '@mipmap/ic_launcher',
        ),
      );

      await plugin.show(
        kMealConfirmNotificationId,
        '✓ ${slot.shortLabel} logged: ${option.title}',
        '~${option.approxCalories} kcal • Today eaten: $todayEatenKcal kcal',
        details,
      );
    } catch (e) {
      debugPrint('Could not show confirmation notification: $e');
    }
  }

  NotificationDetails _buildMealNotificationDetails(MealSlot slot) {
    final actions = <AndroidNotificationAction>[];
    for (final optId in slot.quickNotificationOptionIds) {
      final opt = MealCheckinCatalog.findOption(slot, optId);
      if (opt == null) continue;
      final shortTitle = opt.title.split(' ').first;
      final label = opt.isSkipped
          ? '$shortTitle (0)'
          : '$shortTitle (${opt.approxCalories})';
      actions.add(
        AndroidNotificationAction(
          'meal_opt:${slot.key}:${opt.id}',
          label,
          showsUserInterface: false,
          cancelNotification: true,
        ),
      );
    }

    return NotificationDetails(
      android: AndroidNotificationDetails(
        kMealChannelId,
        kMealChannelName,
        channelDescription:
            'Scheduled Breakfast, Lunch, Tea/Coffee and Dinner 1-tap check-in reminders',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        styleInformation: BigTextStyleInformation(slot.notificationBody),
        actions: actions,
      ),
    );
  }

  /// Schedules 4 daily offline reminders (Breakfast, Lunch, Tea/Coffee, Dinner)
  /// that fire even when the app is closed or after device reboot, with 1-tap
  /// inline action buttons that log directly without opening the app.
  Future<void> scheduleDailyMealReminders() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    if (!_isInitialized) await init();
    if (!await isMealRemindersEnabled()) return;

    try {
      await _mealNotifChannel.invokeMethod<void>('scheduleDailyReminders');
      return;
    } catch (e) {
      debugPrint('Native custom meal reminder schedule fallback: $e');
    }

    for (final slot in MealSlot.values) {
      final mealDetails = _buildMealNotificationDetails(slot);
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
    await MealCheckinRepository.appendLog(
      '[NOTIF_SCHEDULED] 4 daily meal reminders armed with 1-tap actions',
    );
  }

  /// Fires a meal check-in notification (immediately or after [delaySeconds])
  /// so the user can test logging from the notification shade even with the
  /// app minimized or terminated.
  Future<void> triggerMealReminderNotification(
    MealSlot slot, {
    int delaySeconds = 0,
  }) async {
    if (!_isInitialized) await init();
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _mealNotifChannel.invokeMethod<void>('triggerMealNotification', {
          'slot': slot.key,
          'delaySeconds': delaySeconds,
        });
        return;
      } catch (e) {
        debugPrint('Native custom meal notification fallback: $e');
      }
    }
    final details = _buildMealNotificationDetails(slot);
    if (delaySeconds <= 0) {
      await _notificationsPlugin.show(
        slot.notificationId,
        slot.promptTitle,
        slot.notificationBody,
        details,
        payload: 'meal:${slot.key}',
      );
      await MealCheckinRepository.appendLog(
        '[NOTIF_TEST_SHOWN] ${slot.shortLabel} notification shown',
      );
      return;
    }

    final when = tz.TZDateTime.now(tz.local).add(Duration(seconds: delaySeconds));
    await _notificationsPlugin.zonedSchedule(
      slot.notificationId + 50,
      slot.promptTitle,
      slot.notificationBody,
      when,
      details,
      payload: 'meal:${slot.key}',
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
    await MealCheckinRepository.appendLog(
      '[NOTIF_TEST_SCHEDULED] ${slot.shortLabel} in ${delaySeconds}s',
    );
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

  /// Cancel a specific meal slot's notification when logged manually in-app
  Future<void> cancelSlotMealNotification(
    MealSlot slot, {
    String? dateKey,
  }) async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _mealNotifChannel.invokeMethod<void>('cancelSlotNotification', {
          'slot': slot.key,
          'dateKey': dateKey,
        });
      } catch (_) {}
    }
    await _notificationsPlugin.cancel(slot.notificationId);
  }
}
