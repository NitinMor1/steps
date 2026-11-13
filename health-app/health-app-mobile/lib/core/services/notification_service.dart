import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const int kLiveStatsNotificationId = 888;
  static const String kLiveStatsChannelId = 'live_step_tracking_channel';
  static const String kLiveStatsChannelName = 'Real-time Step & Calorie Tracker';
  static const String kPrefPersistentNotificationEnabled = 'pref_persistent_notification_enabled';

  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _notificationsPlugin.initialize(initSettings);

    // Create high-priority notification channel
    const androidChannel = AndroidNotificationChannel(
      kLiveStatsChannelId,
      kLiveStatsChannelName,
      description: 'Shows live steps, burned calories and distance in the notification bar',
      importance: Importance.low, // low so it doesn't make sound/vibrate on every step update
      showBadge: false,
    );

    final androidImplementation = _notificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    if (androidImplementation != null) {
      await androidImplementation.createNotificationChannel(androidChannel);
      await androidImplementation.requestNotificationsPermission();
    }

    _isInitialized = true;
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
      ongoing: true, // Cannot be swiped away (Persistent notification bar)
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
