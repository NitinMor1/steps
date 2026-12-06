import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/dio_client.dart';
import '../providers/auth_provider.dart';
import '../services/health_calculator.dart';
import '../services/local_health_storage.dart';
import '../services/step_tracker_service.dart';

const _stepTrackingChannel = MethodChannel('com.nitin.mor/step_tracking');

class DailyActivityEntry {
  final String date; // YYYY-MM-DD
  final int steps;
  final double distanceMeters;
  final double activeCalories;
  final int activeMinutes;

  const DailyActivityEntry({
    required this.date,
    required this.steps,
    required this.distanceMeters,
    required this.activeCalories,
    required this.activeMinutes,
  });

  double get distanceKm => distanceMeters / 1000.0;
}

String _formatDate(DateTime dt) {
  return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}

final activityHistoryProvider =
    FutureProvider.family<List<DailyActivityEntry>, int>((ref, days) async {
  final stepState = ref.watch(stepTrackerProvider);
  final user = ref.watch(authProvider).valueOrNull;

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final start = today.subtract(Duration(days: days - 1));
  final todayStr = _formatDate(today);
  final fromStr = _formatDate(start);

  final byDate = <String, DailyActivityEntry>{};

  void mergeEntry(DailyActivityEntry entry) {
    final existing = byDate[entry.date];
    if (existing == null || entry.steps >= existing.steps) {
      byDate[entry.date] = entry;
    }
  }

  // 1. Local archived history
  try {
    final local = await LocalHealthStorage.init();
    for (final item in local.getDailyHistory()) {
      final date = item['date']?.toString().substring(0, 10);
      if (date == null || date.length != 10) continue;
      final steps = (item['steps'] as num?)?.toInt() ?? 0;
      mergeEntry(DailyActivityEntry(
        date: date,
        steps: steps,
        distanceMeters: (item['distanceMeters'] as num?)?.toDouble() ?? 0.0,
        activeCalories: (item['calories'] as num?)?.toDouble() ??
            (item['activeCalories'] as num?)?.toDouble() ??
            0.0,
        activeMinutes: (item['activeMinutes'] as num?)?.toInt() ?? 0,
      ));
    }
  } catch (e) {
    debugPrint('Could not read local daily history: $e');
  }

  // 2. Native Android background service history (captures midnight rollovers while closed)
  if (defaultTargetPlatform == TargetPlatform.android) {
    try {
      final nativeList =
          await _stepTrackingChannel.invokeListMethod<dynamic>('getDailyHistory');
      if (nativeList != null) {
        for (final raw in nativeList) {
          if (raw is! Map) continue;
          final item = Map<String, dynamic>.from(raw);
          final date = item['date']?.toString();
          if (date == null || date.length != 10) continue;
          mergeEntry(DailyActivityEntry(
            date: date,
            steps: (item['steps'] as num?)?.toInt() ?? 0,
            distanceMeters: (item['distanceMeters'] as num?)?.toDouble() ?? 0.0,
            activeCalories: (item['activeCalories'] as num?)?.toDouble() ?? 0.0,
            activeMinutes: (item['activeMinutes'] as num?)?.toInt() ?? 0,
          ));
        }
      }
    } catch (e) {
      debugPrint('Could not read native daily history: $e');
    }
  }

  // 3. Cloud backend history (when logged in)
  if (user != null && !user.isGuest) {
    try {
      final dio = ref.read(dioClientProvider);
      final response = await dio.get(
        '/activity/history',
        queryParameters: {'from': fromStr, 'to': todayStr},
      );
      final raw = response.data;
      final listData = (raw is Map && raw['data'] is List)
          ? raw['data'] as List<dynamic>
          : (raw is List ? raw : const <dynamic>[]);

      for (final rawItem in listData) {
        if (rawItem is! Map) continue;
        final item = Map<String, dynamic>.from(rawItem);
        final rawDate = item['date']?.toString();
        if (rawDate == null || rawDate.length < 10) continue;
        final date = rawDate.substring(0, 10);
        final steps = (item['steps'] as num?)?.toInt() ?? 0;
        mergeEntry(DailyActivityEntry(
          date: date,
          steps: steps,
          distanceMeters: (item['distanceMeters'] as num?)?.toDouble() ?? 0.0,
          activeCalories: (item['activeCalories'] as num?)?.toDouble() ?? 0.0,
          activeMinutes: (item['activeMinutes'] as num?)?.toInt() ?? 0,
        ));
      }
    } catch (e) {
      debugPrint('Could not fetch backend activity history: $e');
    }
  }

  // 4. Always overlay live today's stepState
  final profile = ref.read(stepTrackerProvider.notifier).biometricProfile;
  mergeEntry(DailyActivityEntry(
    date: todayStr,
    steps: stepState.todaySteps,
    distanceMeters: stepState.distanceMeters > 0
        ? stepState.distanceMeters
        : HealthCalculator.calculateDistanceMeters(stepState.todaySteps, profile),
    activeCalories: stepState.activeCalories > 0
        ? stepState.activeCalories
        : HealthCalculator.calculateActiveCalories(stepState.todaySteps, profile),
    activeMinutes: stepState.activeMinutes > 0
        ? stepState.activeMinutes
        : HealthCalculator.calculateActiveMinutes(stepState.todaySteps),
  ));

  // Build dense chronological list for the requested window
  final result = <DailyActivityEntry>[];
  for (int i = 0; i < days; i++) {
    final d = start.add(Duration(days: i));
    final key = _formatDate(d);
    result.add(
      byDate[key] ??
          DailyActivityEntry(
            date: key,
            steps: 0,
            distanceMeters: 0,
            activeCalories: 0,
            activeMinutes: 0,
          ),
    );
  }
  return result;
});
