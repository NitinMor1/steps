import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'health_calculator.dart';
import 'notification_service.dart';
import 'local_health_storage.dart';
import '../network/dio_client.dart';
import '../providers/auth_provider.dart';

class StepTrackingState {
  final int todaySteps;
  final double distanceKm;
  final double distanceMeters;
  final double activeCalories;
  final double restingCalories;
  final int activeMinutes;
  final int stepGoal;
  final bool isTracking;
  final String? error;

  const StepTrackingState({
    this.todaySteps = 0,
    this.distanceKm = 0.0,
    this.distanceMeters = 0.0,
    this.activeCalories = 0.0,
    this.restingCalories = 0.0,
    this.activeMinutes = 0,
    this.stepGoal = 10000,
    this.isTracking = false,
    this.error,
  });

  double get progressPercent => stepGoal > 0 ? (todaySteps / stepGoal * 100).clamp(0.0, 100.0) : 0.0;

  StepTrackingState copyWith({
    int? todaySteps,
    double? distanceKm,
    double? distanceMeters,
    double? activeCalories,
    double? restingCalories,
    int? activeMinutes,
    int? stepGoal,
    bool? isTracking,
    String? error,
  }) {
    return StepTrackingState(
      todaySteps: todaySteps ?? this.todaySteps,
      distanceKm: distanceKm ?? this.distanceKm,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      activeCalories: activeCalories ?? this.activeCalories,
      restingCalories: restingCalories ?? this.restingCalories,
      activeMinutes: activeMinutes ?? this.activeMinutes,
      stepGoal: stepGoal ?? this.stepGoal,
      isTracking: isTracking ?? this.isTracking,
      error: error ?? this.error,
    );
  }
}

class StepTrackerNotifier extends StateNotifier<StepTrackingState> {
  final Ref _ref;
  StreamSubscription<StepCount>? _stepCountSubscription;
  Timer? _midnightCheckTimer;
  BiometricProfile _profile = const BiometricProfile();

  static const String _kLastDayKey = 'pedometer_last_day';
  static const String _kSavedTodaySteps = 'pedometer_today_steps';
  static const String _kLastRawSensorSteps = 'pedometer_last_raw_sensor_steps';
  static const String _kSavedStepGoal = 'pedometer_step_goal';

  DateTime _lastSyncTime = DateTime.now().subtract(const Duration(minutes: 10));

  StepTrackerNotifier(this._ref) : super(const StepTrackingState()) {
    _init();
  }

  Future<void> _init() async {
    await _loadSavedState();
    _startMidnightChecker();
    await startTracking();
  }

  /// 1. Load saved steps on boot/app restart so previous steps (e.g. 200) are never lost
  Future<void> _loadSavedState() async {
    final prefs = await SharedPreferences.getInstance();
    final todayStr = _getTodayDateString();
    final savedDay = prefs.getString(_kLastDayKey) ?? todayStr;
    final savedGoal = prefs.getInt(_kSavedStepGoal) ?? 10000;

    int currentTodaySteps = 0;

    if (savedDay == todayStr) {
      // Same day: restore accumulated steps from before reboot or app kill
      currentTodaySteps = prefs.getInt(_kSavedTodaySteps) ?? 0;
    } else {
      // Day has changed since last session: archive yesterday's steps and reset to 0
      final yesterdaySteps = prefs.getInt(_kSavedTodaySteps) ?? 0;
      if (yesterdaySteps > 0) {
        await _archiveDay(savedDay, yesterdaySteps);
      }
      await prefs.setString(_kLastDayKey, todayStr);
      await prefs.setInt(_kSavedTodaySteps, 0);
      await prefs.remove(_kLastRawSensorSteps);
      currentTodaySteps = 0;
    }

    _updateCalculations(currentTodaySteps, goal: savedGoal);

    // Immediately restore persistent notification showing previous steps on phone reboot / app launch
    await NotificationService().init();
    await NotificationService().updateLiveStatsNotification(
      steps: state.todaySteps,
      calories: state.activeCalories,
      distanceKm: state.distanceKm,
      stepGoal: state.stepGoal,
    );
  }

  /// 2. Midnight checker runs every 30 seconds to archive yesterday and start day fresh at 12:00 AM
  void _startMidnightChecker() {
    _midnightCheckTimer?.cancel();
    _midnightCheckTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      await _checkMidnightReset();
    });
  }

  Future<void> _checkMidnightReset() async {
    final prefs = await SharedPreferences.getInstance();
    final todayStr = _getTodayDateString();
    final savedDay = prefs.getString(_kLastDayKey);

    if (savedDay != null && savedDay != todayStr) {
      // Midnight crossed! Archive yesterday
      final yesterdaySteps = prefs.getInt(_kSavedTodaySteps) ?? state.todaySteps;
      await _archiveDay(savedDay, yesterdaySteps);

      // Start new day with 0 steps
      await prefs.setString(_kLastDayKey, todayStr);
      await prefs.setInt(_kSavedTodaySteps, 0);
      await prefs.remove(_kLastRawSensorSteps);

      _updateCalculations(0);

      // Reset live notification bar to 0 for the fresh day
      await NotificationService().updateLiveStatsNotification(
        steps: 0,
        calories: 0.0,
        distanceKm: 0.0,
        stepGoal: state.stepGoal,
      );
    }
  }

  Future<void> _archiveDay(String dateStr, int steps) async {
    try {
      final distanceM = HealthCalculator.calculateDistanceMeters(steps, _profile);
      final calories = HealthCalculator.calculateActiveCalories(steps, _profile);
      final activeMins = HealthCalculator.calculateActiveMinutes(steps);

      final local = await LocalHealthStorage.init();
      await local.archiveDailySummary(
        date: dateStr,
        steps: steps,
        distanceMeters: distanceM,
        calories: calories,
        activeMinutes: activeMins,
      );

      // Sync with cloud backend
      final user = _ref.read(authProvider).valueOrNull;
      if (user != null && !user.isGuest) {
        final dio = _ref.read(dioProvider);
        await dio.post('/activity/sync', data: {
          'date': dateStr,
          'steps': steps,
          'distanceMeters': distanceM,
          'activeCalories': calories,
          'activeMinutes': activeMins,
        });
      }
    } catch (e) {
      debugPrint('Failed to archive day $dateStr: $e');
    }
  }

  /// Request runtime permission and start listening to hardware pedometer
  Future<void> startTracking() async {
    try {
      final status = await Permission.activityRecognition.request();
      if (status.isDenied || status.isPermanentlyDenied) {
        state = state.copyWith(
          error: 'Activity Recognition permission is required to track steps automatically.',
          isTracking: false,
        );
        return;
      }

      await NotificationService().init();

      _stepCountSubscription?.cancel();
      _stepCountSubscription = Pedometer.stepCountStream.listen(
        _onStepCount,
        onError: _onStepCountError,
        cancelOnError: false,
      );

      state = state.copyWith(isTracking: true, error: null);
    } catch (e) {
      state = state.copyWith(error: 'Failed to initialize step counter: $e', isTracking: false);
    }
  }

  /// 3. Resilient Step Counter Engine: Handles Normal Steps & Phone Reboots Seamlessly
  void _onStepCount(StepCount event) async {
    final currentSensorSteps = event.steps;
    final prefs = await SharedPreferences.getInstance();
    final todayStr = _getTodayDateString();
    final savedDay = prefs.getString(_kLastDayKey) ?? todayStr;

    // A. Check if date changed
    if (savedDay != todayStr) {
      await _checkMidnightReset();
    }

    int accumulatedTodaySteps = prefs.getInt(_kSavedTodaySteps) ?? state.todaySteps;
    int? lastRawSensorSteps = prefs.getInt(_kLastRawSensorSteps);

    if (lastRawSensorSteps == null) {
      // First event of this boot session
      lastRawSensorSteps = currentSensorSteps;
    } else if (currentSensorSteps >= lastRawSensorSteps) {
      // Normal continuous operation: phone stayed on
      final delta = currentSensorSteps - lastRawSensorSteps;
      accumulatedTodaySteps += delta;
      lastRawSensorSteps = currentSensorSteps;
    } else {
      // 📱 PHONE WAS SWITCHED OFF AND RESTARTED!
      // The hardware sensor reset to near zero on reboot.
      // We add the steps taken in the new boot session to the previously preserved steps!
      accumulatedTodaySteps += currentSensorSteps;
      lastRawSensorSteps = currentSensorSteps;
    }

    // Persist immediately to disk
    await prefs.setInt(_kSavedTodaySteps, accumulatedTodaySteps);
    await prefs.setInt(_kLastRawSensorSteps, lastRawSensorSteps);
    await prefs.setString(_kLastDayKey, todayStr);

    // Update state to trigger real-time UI updates on Homepage
    _updateCalculations(accumulatedTodaySteps);

    // Update persistent notification bar in real time
    await NotificationService().updateLiveStatsNotification(
      steps: state.todaySteps,
      calories: state.activeCalories,
      distanceKm: state.distanceKm,
      stepGoal: state.stepGoal,
    );

    // Periodically sync with backend
    if (DateTime.now().difference(_lastSyncTime).inMinutes >= 5) {
      _lastSyncTime = DateTime.now();
      await _syncWithCloudOrLocal();
    }
  }

  void _onStepCountError(dynamic error) {
    debugPrint('Pedometer error: $error');
    state = state.copyWith(error: 'Step counter sensor error: $error');
  }

  void _updateCalculations(int steps, {int? goal}) {
    final distanceMeters = HealthCalculator.calculateDistanceMeters(steps, _profile);
    final distanceKm = HealthCalculator.calculateDistanceKm(steps, _profile);
    final activeCalories = HealthCalculator.calculateActiveCalories(steps, _profile);
    final restingCalories = HealthCalculator.calculateRestingCaloriesToday(_profile);
    final activeMinutes = HealthCalculator.calculateActiveMinutes(steps);

    state = state.copyWith(
      todaySteps: steps,
      distanceMeters: distanceMeters,
      distanceKm: double.parse(distanceKm.toStringAsFixed(2)),
      activeCalories: activeCalories,
      restingCalories: restingCalories,
      activeMinutes: activeMinutes,
      stepGoal: goal ?? state.stepGoal,
    );
  }

  Future<void> _syncWithCloudOrLocal() async {
    try {
      final local = await LocalHealthStorage.init();
      await local.saveSteps(
        steps: state.todaySteps,
        distanceMeters: state.distanceMeters,
        calories: state.activeCalories,
      );
    } catch (_) {}

    final user = _ref.read(authProvider).valueOrNull;
    if (user != null && !user.isGuest) {
      try {
        final dio = _ref.read(dioProvider);
        await dio.post('/activity/sync', data: {
          'date': _getTodayDateString(),
          'steps': state.todaySteps,
          'distanceMeters': state.distanceMeters,
          'activeCalories': state.activeCalories,
          'restingCalories': state.restingCalories,
          'activeMinutes': state.activeMinutes,
        });
      } catch (e) {
        debugPrint('Cloud activity sync failed (offline): $e');
      }
    }
  }

  String _getTodayDateString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> setStepGoal(int goal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kSavedStepGoal, goal);
    state = state.copyWith(stepGoal: goal);

    await NotificationService().updateLiveStatsNotification(
      steps: state.todaySteps,
      calories: state.activeCalories,
      distanceKm: state.distanceKm,
      stepGoal: state.stepGoal,
    );
  }

  @override
  void dispose() {
    _stepCountSubscription?.cancel();
    _midnightCheckTimer?.cancel();
    super.dispose();
  }
}

/// Global provider for real-time live step tracking
final stepTrackerProvider =
    StateNotifierProvider<StepTrackerNotifier, StepTrackingState>((ref) {
  return StepTrackerNotifier(ref);
});
