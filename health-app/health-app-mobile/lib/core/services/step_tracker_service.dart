import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'health_calculator.dart';
import 'notification_service.dart';
import 'local_health_storage.dart';
import '../network/dio_client.dart';
import '../providers/auth_provider.dart';
import '../models/user_model.dart';
import '../constants/app_constants.dart';

const _stepTrackingChannel = MethodChannel('com.nitin.mor/step_tracking');
const _stepTrackingEvents = EventChannel('com.nitin.mor/step_tracking/events');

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
    bool clearError = false,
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
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class StepTrackerNotifier extends StateNotifier<StepTrackingState>
    with WidgetsBindingObserver {
  final Ref _ref;
  StreamSubscription<StepCount>? _stepCountSubscription;
  StreamSubscription<dynamic>? _nativeStepSubscription;
  Future<void> _stepEventQueue = Future<void>.value();
  Future<void> _nativeSnapshotQueue = Future<void>.value();
  Timer? _midnightCheckTimer;
  Timer? _exactMidnightTimer;
  BiometricProfile _profile = const BiometricProfile();

  static const String _kLastDayKey = 'pedometer_last_day';
  static const String _kSavedTodaySteps = 'pedometer_today_steps';
  static const String _kLastRawSensorSteps = 'pedometer_last_raw_sensor_steps';
  static const String _kSavedStepGoal = 'pedometer_step_goal';
  static const String _kSavedHeightCm = 'user_height_cm';
  static const String _kSavedWeightKg = 'user_weight_kg';
  static const String _kSavedAge = 'user_age';
  static const String _kSavedGender = 'user_gender';

  DateTime _lastSyncTime = DateTime.now().subtract(const Duration(minutes: 10));
  String? _activeUserId;

  StepTrackerNotifier(this._ref) : super(const StepTrackingState()) {
    WidgetsBinding.instance.addObserver(this);
    _activeUserId = _ref.read(authProvider).valueOrNull?.id;
    _ref.listen<AsyncValue<AppUser?>>(authProvider, (previous, next) {
      if (!next.hasValue) return;
      _onAuthChanged(previous?.valueOrNull, next.valueOrNull);
    });
    _init();
  }

  Future<void> _onAuthChanged(AppUser? prevUser, AppUser? nextUser) async {
    final nextId = nextUser?.id;
    if (nextId == _activeUserId) {
      await _syncNativeCredentials();
      return;
    }

    final isGuestUpgrade =
        prevUser != null && prevUser.isGuest && nextUser != null && !nextUser.isGuest;
    _activeUserId = nextId;

    if (!isGuestUpgrade && prevUser != null) {
      _profile = const BiometricProfile();
      _updateCalculations(0, goal: 10000);
      final prefs = await SharedPreferences.getInstance();
      for (final key in [
        _kSavedTodaySteps,
        _kLastDayKey,
        _kSavedStepGoal,
        _kSavedHeightCm,
        _kSavedWeightKg,
        _kSavedAge,
        _kSavedGender,
      ]) {
        await prefs.remove(key);
      }
      final local = await LocalHealthStorage.init();
      await local.clearAll();
      if (defaultTargetPlatform == TargetPlatform.android) {
        try {
          await _stepTrackingChannel.invokeMethod<void>('resetAccount');
        } catch (e) {
          debugPrint('Could not reset native step account: $e');
        }
      }
    }

    if (nextUser != null) {
      await _syncNativeCredentials();
      await _restoreTodayFromBackendIfNeeded(force: !isGuestUpgrade);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _onAppResumed();
  }

  Future<void> _onAppResumed() async {
    await _checkMidnightReset();
    _scheduleExactMidnightReset();
    if (!state.isTracking) {
      await startTracking();
    } else {
      await _refreshFromNative();
    }
  }

  Future<void> _refreshFromNative() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _pullNativeRefreshedTokens();
      final snapshot = await _stepTrackingChannel
          .invokeMapMethod<String, dynamic>('getSnapshot');
      if (snapshot != null) await _applyNativeSnapshot(snapshot);
      await _mergeNativeDailyHistory();
      await _syncNativeCredentials();
      await _syncWithCloudOrLocal();
    } catch (error) {
      debugPrint('Could not refresh background step count: $error');
    }
  }

  Future<void> _pullNativeRefreshedTokens() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final tokens = await _stepTrackingChannel
          .invokeMapMethod<String, String>('consumeRefreshedTokens');
      if (tokens == null) return;
      final access = tokens['accessToken'];
      final refresh = tokens['refreshToken'];
      if (access != null && access.isNotEmpty && refresh != null && refresh.isNotEmpty) {
        const secureStorage = FlutterSecureStorage();
        await secureStorage.write(key: 'access_token', value: access);
        await secureStorage.write(key: 'refresh_token', value: refresh);
        await _ref.read(authProvider.notifier).saveTokens(access, refresh);
      }
    } catch (e) {
      debugPrint('Could not pull native refreshed tokens: $e');
    }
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

    final height = prefs.getDouble(_kSavedHeightCm) ?? 170.0;
    final weight = prefs.getDouble(_kSavedWeightKg) ?? 70.0;
    final age = prefs.getInt(_kSavedAge) ?? 28;
    final genderStr = prefs.getString(_kSavedGender) ?? 'male';
    _profile = BiometricProfile(
      heightCm: height,
      weightKg: weight,
      age: age,
      gender: genderStr == 'female'
          ? UserGender.female
          : (genderStr == 'male' ? UserGender.male : UserGender.other),
    );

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
  }

  /// 2. Midnight checker runs at exact 12:00 AM + every 30 seconds to archive yesterday and start day fresh
  void _startMidnightChecker() {
    _midnightCheckTimer?.cancel();
    _midnightCheckTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      await _checkMidnightReset();
    });
    _scheduleExactMidnightReset();
  }

  void _scheduleExactMidnightReset() {
    _exactMidnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1).add(const Duration(seconds: 1));
    final delay = nextMidnight.difference(now);
    _exactMidnightTimer = Timer(delay, () async {
      await _checkMidnightReset();
      if (defaultTargetPlatform == TargetPlatform.android) {
        await _refreshFromNative();
      }
      _scheduleExactMidnightReset();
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
      if (status.isDenied || status.isPermanentlyDenied || status.isRestricted) {
        state = state.copyWith(
          error: 'Activity Recognition permission is required to track steps automatically.',
          isTracking: false,
        );
        return;
      }

      if (defaultTargetPlatform == TargetPlatform.android) {
        final notifStatus = await Permission.notification.status;
        if (!notifStatus.isGranted) {
          await Permission.notification.request();
        }
      }

      await NotificationService().init();
      _stepCountSubscription?.cancel();
      _stepCountSubscription = null;
      if (defaultTargetPlatform == TargetPlatform.android) {
        await _nativeStepSubscription?.cancel();
        _nativeStepSubscription = _stepTrackingEvents.receiveBroadcastStream().listen(
          _queueNativeSnapshot,
          onError: _onNativeStepChannelError,
          cancelOnError: false,
        );

        final prefs = await SharedPreferences.getInstance();
        await _stepTrackingChannel.invokeMethod<void>('startTracking', {
          'todaySteps': state.todaySteps,
          'lastRawSensorSteps': prefs.getInt(_kLastRawSensorSteps) ?? -1,
          'lastDay': prefs.getString(_kLastDayKey) ?? _getTodayDateString(),
          'stepGoal': state.stepGoal,
          'baseUrl': AppConstants.defaultBaseUrl,
          'heightCm': _profile.heightCm,
          'weightKg': _profile.weightKg,
        });

        await _pullNativeRefreshedTokens();
        final snapshot = await _stepTrackingChannel
            .invokeMapMethod<String, dynamic>('getSnapshot');
        if (snapshot != null) await _applyNativeSnapshot(snapshot);
        await _mergeNativeDailyHistory();
        await _syncNativeCredentials();
        await _restoreTodayFromBackendIfNeeded();
      } else {
        _stepCountSubscription = Pedometer.stepCountStream.listen(
          _queueStepCount,
          onError: _onStepCountError,
          cancelOnError: false,
        );
        state = state.copyWith(isTracking: true, clearError: true);
      }
    } catch (e) {
      state = state.copyWith(error: 'Failed to initialize step counter: $e', isTracking: false);
    }
  }

  Future<void> _mergeNativeDailyHistory() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final rawList = await _stepTrackingChannel
          .invokeListMethod<dynamic>('getDailyHistory');
      if (rawList == null || rawList.isEmpty) return;

      final local = await LocalHealthStorage.init();
      final existingByDate = {
        for (final item in local.getDailyHistory())
          if (item['date'] != null) item['date'].toString(): item,
      };

      for (final item in rawList) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);
        final date = map['date']?.toString();
        final steps = (map['steps'] as num?)?.toInt() ?? 0;
        if (date == null || date.isEmpty || steps <= 0) continue;

        final prevSteps = (existingByDate[date]?['steps'] as num?)?.toInt() ?? 0;
        if (steps >= prevSteps) {
          final distM = (map['distanceMeters'] as num?)?.toDouble() ??
              HealthCalculator.calculateDistanceMeters(steps, _profile);
          final cal = (map['activeCalories'] as num?)?.toDouble() ??
              HealthCalculator.calculateActiveCalories(steps, _profile);
          final mins = (map['activeMinutes'] as num?)?.toInt() ??
              HealthCalculator.calculateActiveMinutes(steps);
          await local.archiveDailySummary(
            date: date,
            steps: steps,
            distanceMeters: distM,
            calories: cal,
            activeMinutes: mins,
          );
        }
      }
    } catch (e) {
      debugPrint('Could not merge native daily history: $e');
    }
  }

  Future<void> _restoreTodayFromBackendIfNeeded({bool force = false}) async {
    final user = _ref.read(authProvider).valueOrNull;
    if (user == null || user.isGuest) return;
    try {
      final todayStr = _getTodayDateString();
      final dio = _ref.read(dioClientProvider);
      final response = await dio.get(
        '/activity/today',
        queryParameters: {'date': todayStr},
      );
      final raw = response.data;
      final data = (raw is Map && raw['data'] is Map)
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : (raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{});
      final rawDate = data['date']?.toString();
      final backendDate =
          rawDate != null && rawDate.length >= 10 ? rawDate.substring(0, 10) : todayStr;
      if (backendDate != todayStr) {
        debugPrint('Ignoring stale backend activity from $backendDate (today is $todayStr)');
        return;
      }
      final backendSteps = (data['steps'] as num?)?.toInt() ?? 0;
      if (force || backendSteps > state.todaySteps) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_kSavedTodaySteps, backendSteps);
        await prefs.setString(_kLastDayKey, todayStr);
        _updateCalculations(backendSteps);
        if (defaultTargetPlatform == TargetPlatform.android) {
          await _stepTrackingChannel.invokeMethod<void>('setTodaySteps', {
            'todaySteps': backendSteps,
          });
        }
      }
    } catch (e) {
      debugPrint('Could not restore today steps from backend: $e');
    }
  }

  Future<void> _applyNativeSnapshot(dynamic event) async {
    if (event is! Map) return;
    final snapshot = Map<String, dynamic>.from(event);
    final todayStr = _getTodayDateString();
    final snapshotDate = snapshot['date']?.toString() ?? todayStr;
    final rawSnapshotSteps = (snapshot['todaySteps'] as num?)?.toInt() ?? state.todaySteps;
    final steps = snapshotDate == todayStr ? rawSnapshotSteps : 0;
    final rawSteps = (snapshot['rawSensorSteps'] as num?)?.toInt();
    final goal = (snapshot['stepGoal'] as num?)?.toInt() ?? state.stepGoal;
    final sensorReady = snapshot['sensorReady'] == true;
    final sensorAvailable = snapshot['sensorAvailable'] == true;

    final prefs = await SharedPreferences.getInstance();
    final previousDate = prefs.getString(_kLastDayKey);
    final previousSteps = prefs.getInt(_kSavedTodaySteps) ?? 0;
    if (previousDate != null && previousDate != todayStr && previousSteps > 0) {
      await _archiveDay(previousDate, previousSteps);
    }
    if (snapshotDate != todayStr && rawSnapshotSteps > 0) {
      await _archiveDay(snapshotDate, rawSnapshotSteps);
    }

    await prefs.setString(_kLastDayKey, todayStr);
    await prefs.setInt(_kSavedTodaySteps, steps);
    if (rawSteps != null && rawSteps >= 0) {
      await prefs.setInt(_kLastRawSensorSteps, rawSteps);
    }

    _updateCalculations(steps, goal: goal);
    if (sensorReady && !sensorAvailable) {
      state = state.copyWith(
        isTracking: false,
        error: 'This phone does not provide a step counter sensor.',
      );
    } else {
      state = state.copyWith(isTracking: sensorAvailable, clearError: true);
    }

    if (DateTime.now().difference(_lastSyncTime).inMinutes >= 2) {
      _lastSyncTime = DateTime.now();
      await _syncWithCloudOrLocal();
    }
  }

  void _queueNativeSnapshot(dynamic event) {
    _nativeSnapshotQueue = _nativeSnapshotQueue
        .then((_) => _applyNativeSnapshot(event))
        .catchError((Object error) {
          debugPrint('Could not apply native step update: $error');
        });
  }

  Future<void> _syncNativeCredentials() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final auth = _ref.read(authProvider);
    if (auth.isLoading) return;
    final user = auth.valueOrNull;
    if (user == null || user.isGuest) {
      await _stepTrackingChannel.invokeMethod<void>('updateCredentials', {
        'clearCredentials': true,
        'baseUrl': AppConstants.defaultBaseUrl,
      });
      return;
    }

    const secureStorage = FlutterSecureStorage();
    final accessToken = await secureStorage.read(key: 'access_token');
    final refreshToken = await secureStorage.read(key: 'refresh_token');
    if (accessToken == null || accessToken.isEmpty) return;
    await _stepTrackingChannel.invokeMethod<void>('updateCredentials', {
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'baseUrl': AppConstants.defaultBaseUrl,
    });
  }

  /// 3. Resilient Step Counter Engine: Handles Normal Steps & Phone Reboots Seamlessly
  void _queueStepCount(StepCount event) {
    _stepEventQueue = _stepEventQueue
        .then((_) => _onStepCount(event))
        .catchError((Object error) => _onStepCountError(error));
  }

  Future<void> _onStepCount(StepCount event) async {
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

  void _onNativeStepChannelError(dynamic error) {
    debugPrint('Native step tracking channel error: $error');
    if (error is MissingPluginException &&
        defaultTargetPlatform == TargetPlatform.android &&
        _stepCountSubscription == null) {
      // This fallback keeps foreground counting usable if an old APK is still
      // installed. Background tracking requires rebuilding with MainActivity's
      // native EventChannel registration.
      _stepCountSubscription = Pedometer.stepCountStream.listen(
        _queueStepCount,
        onError: _onStepCountError,
        cancelOnError: false,
      );
      state = state.copyWith(
        isTracking: true,
        error: 'Android step tracking needs the latest app build. Foreground counting is active for now.',
      );
      return;
    }
    _onStepCountError(error);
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

    if (defaultTargetPlatform == TargetPlatform.android) {
      await _stepTrackingChannel.invokeMethod<void>('setStepGoal', {
        'stepGoal': goal,
      });
    } else {
      await NotificationService().updateLiveStatsNotification(
        steps: state.todaySteps,
        calories: state.activeCalories,
        distanceKm: state.distanceKm,
        stepGoal: state.stepGoal,
      );
    }
  }

  BiometricProfile get biometricProfile => _profile;

  Future<List<String>> getNativeStepLogs() async {
    if (defaultTargetPlatform != TargetPlatform.android) return const [];
    try {
      final logs = await _stepTrackingChannel.invokeListMethod<String>('getLogs');
      return logs ?? const [];
    } catch (e) {
      return ['Could not read native step logs: $e'];
    }
  }

  Future<void> clearNativeStepLogs() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _stepTrackingChannel.invokeMethod<void>('clearLogs');
    } catch (_) {}
  }

  Future<void> updateBiometrics({
    required double heightCm,
    required double weightKg,
    required int age,
    required UserGender gender,
  }) async {
    _profile = BiometricProfile(
      heightCm: heightCm,
      weightKg: weightKg,
      age: age,
      gender: gender,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kSavedHeightCm, heightCm);
    await prefs.setDouble(_kSavedWeightKg, weightKg);
    await prefs.setInt(_kSavedAge, age);
    await prefs.setString(_kSavedGender, gender.name);
    _updateCalculations(state.todaySteps);

    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _stepTrackingChannel.invokeMethod<void>('updateBiometrics', {
          'heightCm': heightCm,
          'weightKg': weightKg,
        });
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stepCountSubscription?.cancel();
    _nativeStepSubscription?.cancel();
    _midnightCheckTimer?.cancel();
    _exactMidnightTimer?.cancel();
    super.dispose();
  }
}

/// Global provider for real-time live step tracking
final stepTrackerProvider =
    StateNotifierProvider<StepTrackerNotifier, StepTrackingState>((ref) {
  return StepTrackerNotifier(ref);
});
