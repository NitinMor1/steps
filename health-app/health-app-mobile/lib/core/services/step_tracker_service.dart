import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';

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

  double get progressPercent => (todaySteps / stepGoal * 100).clamp(0.0, 100.0);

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
  BiometricProfile _profile = const BiometricProfile();

  static const String _kLastDayKey = 'pedometer_last_day';
  static const String _kBaselineKey = 'pedometer_baseline_steps';
  static const String _kSavedTodaySteps = 'pedometer_today_steps';

  DateTime _lastSyncTime = DateTime.now().subtract(const Duration(minutes: 10));

  StepTrackerNotifier(this._ref) : super(const StepTrackingState()) {
    _init();
  }

  Future<void> _init() async {
    await _loadSavedState();
    await startTracking();
  }

  Future<void> _loadSavedState() async {
    final prefs = await SharedPreferences.getInstance();
    final todayStr = _getTodayDateString();
    final savedDay = prefs.getString(_kLastDayKey);

    int savedSteps = 0;
    if (savedDay == todayStr) {
      savedSteps = prefs.getInt(_kSavedTodaySteps) ?? 0;
    } else {
      // New day started: reset today's steps
      await prefs.setString(_kLastDayKey, todayStr);
      await prefs.setInt(_kSavedTodaySteps, 0);
      await prefs.remove(_kBaselineKey);
    }

    _updateCalculations(savedSteps);
  }

  /// Update user's biometric profile (e.g. from Profile Screen)
  void updateProfile(BiometricProfile profile) {
    _profile = profile;
    _updateCalculations(state.todaySteps);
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

      // Initialize persistent notification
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

  void _onStepCount(StepCount event) async {
    final currentSensorSteps = event.steps;
    final prefs = await SharedPreferences.getInstance();
    final todayStr = _getTodayDateString();
    final savedDay = prefs.getString(_kLastDayKey);

    int? baseline = prefs.getInt(_kBaselineKey);

    // If day changed or no baseline exists yet
    if (savedDay != todayStr || baseline == null || baseline > currentSensorSteps) {
      baseline = currentSensorSteps;
      await prefs.setString(_kLastDayKey, todayStr);
      await prefs.setInt(_kBaselineKey, baseline);
    }

    final todaySteps = (currentSensorSteps - baseline).clamp(0, 200000);
    await prefs.setInt(_kSavedTodaySteps, todaySteps);

    _updateCalculations(todaySteps);

    // Update persistent notification bar in real time
    await NotificationService().updateLiveStatsNotification(
      steps: state.todaySteps,
      calories: state.activeCalories,
      distanceKm: state.distanceKm,
      stepGoal: state.stepGoal,
    );

    // Periodically sync (every 5 minutes or 100 steps)
    if (DateTime.now().difference(_lastSyncTime).inMinutes >= 5) {
      _lastSyncTime = DateTime.now();
      await _syncWithCloudOrLocal();
    }
  }

  void _onStepCountError(dynamic error) {
    debugPrint('Pedometer error: $error');
    state = state.copyWith(error: 'Step counter sensor error: $error');
  }

  void _updateCalculations(int steps) {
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
    );
  }

  Future<void> _syncWithCloudOrLocal() async {
    // 1. Always store locally in guest/offline storage
    try {
      final local = await LocalHealthStorage.init();
      await local.saveSteps(
        steps: state.todaySteps,
        distanceMeters: state.distanceMeters,
        calories: state.activeCalories,
      );
    } catch (_) {}

    // 2. If signed in, sync with backend /activity/sync
    final user = _ref.read(authProvider).valueOrNull;
    if (user != null && !user.isGuest) {
      try {
        final dio = _ref.read(dioProvider);
        await dio.post('/activity/sync', data: {
          'date': DateTime.now().toIso8601String(),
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

  @override
  void dispose() {
    _stepCountSubscription?.cancel();
    super.dispose();
  }
}

/// Global provider for real-time live step tracking
final stepTrackerProvider =
    StateNotifierProvider<StepTrackerNotifier, StepTrackingState>((ref) {
  return StepTrackerNotifier(ref);
});
