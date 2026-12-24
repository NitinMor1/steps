import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/health_profile.dart';
import '../network/dio_client.dart';
import '../providers/auth_provider.dart';
import '../services/local_health_storage.dart';
import '../services/profile_health_insights.dart';
import '../services/step_tracker_service.dart';

final healthProfileProvider =
    StateNotifierProvider<HealthProfileNotifier, AsyncValue<HealthProfile>>(
        (ref) {
  return HealthProfileNotifier(ref);
});

final weightHistoryProvider = FutureProvider<List<WeightRecord>>((ref) async {
  final local = await LocalHealthStorage.init();
  final localRecords = local.getWeightLog().map(WeightRecord.fromMap).toList();
  final user = ref.read(authProvider).valueOrNull;
  if (user == null || user.isGuest) return _sortWeights(localRecords);

  try {
    final dio = ref.read(dioProvider);
    final prefs = await SharedPreferences.getInstance();
    final queued = _decodePendingWeights(prefs.getString('profile_pending_weight_sync'));
    final pending = <Map<String, dynamic>>[];
    for (final record in queued) {
      try {
        await dio.post('/users/me/weights', data: record);
      } catch (_) {
        pending.add(record);
      }
    }
    if (pending.isEmpty) {
      await prefs.remove('profile_pending_weight_sync');
    } else {
      await prefs.setString('profile_pending_weight_sync', jsonEncode(pending));
    }
    final response = await dio.get('/users/me/weights');
    final payload = _unwrap(response.data);
    final remoteRecords = (payload as List<dynamic>)
        .whereType<Map>()
        .map((item) => WeightRecord.fromMap(Map<String, dynamic>.from(item)))
        .toList();
    return _mergeWeights(remoteRecords, localRecords);
  } catch (_) {
    return _sortWeights(localRecords);
  }
});

final activityHistoryProvider =
    FutureProvider.family<List<ActivityDay>, int>((ref, days) async {
  final user = ref.read(authProvider).valueOrNull;
  if (user != null && !user.isGuest) {
    try {
      final end = DateTime.now();
      final start = DateTime(end.year, end.month, end.day)
          .subtract(Duration(days: days - 1));
      final response = await ref
          .read(dioProvider)
          .get('/activity/history', queryParameters: {
        'from': _dateOnly(start),
        'to': _dateOnly(end),
      });
      final payload = _unwrap(response.data);
      final remote = (payload as List<dynamic>)
          .whereType<Map>()
          .map((item) => ActivityDay.fromMap(Map<String, dynamic>.from(item)))
          .toList();
      if (remote.isNotEmpty) return _fillActivityDays(remote, days);
    } catch (_) {}
  }
  return _localActivityDays(ref, days);
});

class HealthProfileNotifier extends StateNotifier<AsyncValue<HealthProfile>> {
  final Ref _ref;

  HealthProfileNotifier(this._ref) : super(const AsyncValue.loading()) {
    _ref.listen(authProvider, (previous, next) {
      if (previous?.valueOrNull?.id != next.valueOrNull?.id) {
        _load();
      }
    });
    _load();
  }

  Future<HealthProfile> _readLocalProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final user = _ref.read(authProvider).valueOrNull;
    final tracked = _ref.read(stepTrackerProvider.notifier).biometricProfile;
    final dobText = prefs.getString('profile_dob');
    final fallbackAge = prefs.getInt('user_age');
    final dob = dobText != null
        ? DateTime.tryParse(dobText)
        : fallbackAge == null
            ? null
            : DateTime(DateTime.now().year - fallbackAge, 1, 1);
    final heightCm = prefs.getDouble('user_height_cm') ?? tracked.heightCm;
    final currentWeightKg = prefs.getDouble('user_weight_kg') ?? tracked.weightKg;
    final isCustomTarget = prefs.getBool('target_weight_custom') ?? false;
    final savedTarget = prefs.getDouble('target_weight_kg');
    final recommendedTarget = ProfileHealthInsights.recommendedTargetWeightKg(
        currentWeightKg, heightCm);
    final resolvedTarget = (isCustomTarget && savedTarget != null && savedTarget > 0)
        ? savedTarget
        : (savedTarget != null &&
                savedTarget > 0 &&
                (savedTarget - currentWeightKg).abs() >= 0.05)
            ? savedTarget
            : recommendedTarget;
    return HealthProfile(
      name: prefs.getString('profile_name') ?? user?.name ?? 'Your profile',
      dateOfBirth: dob,
      heightCm: heightCm,
      heightUnit: prefs.getString('user_height_unit') ?? 'cm',
      currentWeightKg: currentWeightKg,
      targetWeightKg: resolvedTarget,
      gender: tracked.gender,
      activityLevel: ActivityLevelLabel.fromValue(
          prefs.getString('activity_level') ?? 'SEDENTARY'),
      waistCm: prefs.getDouble('waist_cm'),
      bodyFatPercent: prefs.getDouble('body_fat_percent'),
      avatarUrl: user?.avatarUrl,
    );
  }

  Future<void> _load() async {
    try {
      final local = await _readLocalProfile();
      var resolved = local;
      final user = _ref.read(authProvider).valueOrNull;
      if (user != null && !user.isGuest) {
        try {
          final prefs = await SharedPreferences.getInstance();
          if (prefs.getBool('profile_sync_pending') == true) {
            await _ref
                .read(dioProvider)
                .patch('/users/me/profile', data: local.toApiJson());
            await prefs.remove('profile_sync_pending');
          }
          final response =
              await _ref.read(dioProvider).get('/users/me/profile');
          final payload = _unwrap(response.data);
          if (payload is Map) {
            resolved = HealthProfile.fromMap(
              Map<String, dynamic>.from(payload),
              fallbackName: user.name,
              fallback: local,
            );
            final isCustomTarget =
                (await SharedPreferences.getInstance())
                        .getBool('target_weight_custom') ??
                    false;
            if (!isCustomTarget &&
                (resolved.targetWeightKg <= 0 ||
                    (resolved.targetWeightKg - resolved.currentWeightKg).abs() <
                        0.05)) {
              resolved = resolved.copyWith(
                targetWeightKg:
                    ProfileHealthInsights.recommendedTargetWeightKg(
                  resolved.currentWeightKg,
                  resolved.heightCm,
                ),
              );
            }
            await _persistLocal(resolved);
            await _syncTracker(resolved);
          }
        } catch (_) {
          if ((await SharedPreferences.getInstance())
                  .getBool('profile_sync_pending') !=
              true) {
            state = AsyncValue.data(local);
            return;
          }
        }
      }
      state = AsyncValue.data(resolved);
    } catch (error, stack) {
      state = AsyncValue.error(error, stack);
    }
  }

  Future<bool> saveProfile(
    HealthProfile profile, {
    bool markTargetCustom = false,
  }) async {
    if (markTargetCustom) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('target_weight_custom', true);
    }
    await _persistLocal(profile);
    await _syncTracker(profile);
    state = AsyncValue.data(profile);

    final user = _ref.read(authProvider).valueOrNull;
    if (user == null || user.isGuest) return true;
    try {
      await _ref
          .read(dioProvider)
          .patch('/users/me/profile', data: profile.toApiJson());
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('profile_sync_pending');
      return true;
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('profile_sync_pending', true);
      return false;
    }
  }

  Future<bool> addWeightRecord(
      {required double weightKg,
      double? bodyFatPercent,
      DateTime? recordedAt}) async {
    final current = state.valueOrNull ?? await _readLocalProfile();
    final time = recordedAt ?? DateTime.now();
    final next = current.copyWith(
      currentWeightKg: weightKg,
      bodyFatPercent: bodyFatPercent,
    );

    final local = await LocalHealthStorage.init();
    await local.saveWeight(
        weightKg: weightKg, bodyFat: bodyFatPercent, recordedAt: time);
    await _persistLocal(next);
    await _syncTracker(next);
    state = AsyncValue.data(next);

    final user = _ref.read(authProvider).valueOrNull;
    var synced = true;
    if (user != null && !user.isGuest) {
      try {
        await _ref.read(dioProvider).post('/users/me/weights', data: {
          'weightKg': weightKg,
          'bodyFatPercent': bodyFatPercent,
          'recordedAt': time.toIso8601String(),
        });
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('profile_sync_pending');
      } catch (_) {
        synced = false;
        final prefs = await SharedPreferences.getInstance();
        final queued =
            _decodePendingWeights(prefs.getString('profile_pending_weight_sync'));
        queued.add({
          'weightKg': weightKg,
          'bodyFatPercent': bodyFatPercent,
          'recordedAt': time.toIso8601String(),
        });
        await prefs.setString('profile_pending_weight_sync', jsonEncode(queued));
        await prefs.setBool('profile_sync_pending', true);
      }
    }
    _ref.invalidate(weightHistoryProvider);
    return synced;
  }

  Future<void> _persistLocal(HealthProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_name', profile.name);
    if (profile.dateOfBirth != null) {
      await prefs.setString(
          'profile_dob', profile.dateOfBirth!.toIso8601String());
      await prefs.setInt('user_age', profile.age ?? 28);
    }
    await prefs.setDouble('user_height_cm', profile.heightCm);
    await prefs.setString('user_height_unit', profile.heightUnit);
    await prefs.setDouble('user_weight_kg', profile.currentWeightKg);
    await prefs.setDouble('target_weight_kg', profile.targetWeightKg);
    await prefs.setString('user_gender', profile.gender.name);
    await prefs.setString('activity_level', profile.activityLevel.apiValue);
    if (profile.waistCm == null) {
      await prefs.remove('waist_cm');
    } else {
      await prefs.setDouble('waist_cm', profile.waistCm!);
    }
    if (profile.bodyFatPercent == null) {
      await prefs.remove('body_fat_percent');
    } else {
      await prefs.setDouble('body_fat_percent', profile.bodyFatPercent!);
    }
  }

  Future<void> _syncTracker(HealthProfile profile) async {
    await _ref.read(stepTrackerProvider.notifier).updateBiometrics(
          heightCm: profile.heightCm,
          weightKg: profile.currentWeightKg,
          age: profile.age ?? 28,
          gender: profile.gender,
        );
  }
}

List<WeightRecord> _sortWeights(List<WeightRecord> records) {
  records.sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  return records;
}

List<WeightRecord> _mergeWeights(
    List<WeightRecord> primary, List<WeightRecord> local) {
  final merged = [...primary];
  for (final entry in local) {
    final duplicate = merged.any((item) =>
        item.weightKg == entry.weightKg &&
        item.recordedAt.difference(entry.recordedAt).inSeconds.abs() < 10);
    if (!duplicate) merged.add(entry);
  }
  return _sortWeights(merged);
}

List<ActivityDay> _fillActivityDays(List<ActivityDay> records, int days) {
  final byDate = {for (final record in records) _dateOnly(record.date): record};
  final now = DateTime.now();
  return List.generate(days, (index) {
    final date = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: days - index - 1));
    return byDate[_dateOnly(date)] ??
        ActivityDay(
            date: date,
            steps: 0,
            distanceMeters: 0,
            calories: 0,
            activeMinutes: 0);
  });
}

Future<List<ActivityDay>> _localActivityDays(Ref ref, int days) async {
  final storage = await LocalHealthStorage.init();
  final totals = <String, ActivityDay>{};
  for (final record in storage.getDailyHistory()) {
    final day = ActivityDay.fromMap(record);
    totals[_dateOnly(day.date)] = day;
  }
  for (final record in storage.getStepsLog()) {
    final day = ActivityDay.fromMap(record);
    totals[_dateOnly(day.date)] = day;
  }

  final todayState = ref.read(stepTrackerProvider);
  final today = DateTime.now();
  totals[_dateOnly(today)] = ActivityDay(
    date: today,
    steps: todayState.todaySteps,
    distanceMeters: todayState.distanceMeters,
    calories: todayState.activeCalories,
    activeMinutes: todayState.activeMinutes,
  );
  return _fillActivityDays(totals.values.toList(), days);
}

String _dateOnly(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

dynamic _unwrap(dynamic response) {
  if (response is Map && response['data'] != null) return response['data'];
  return response;
}

List<Map<String, dynamic>> _decodePendingWeights(String? raw) {
  if (raw == null || raw.isEmpty) return [];
  try {
    return (jsonDecode(raw) as List<dynamic>)
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  } catch (_) {
    return [];
  }
}
