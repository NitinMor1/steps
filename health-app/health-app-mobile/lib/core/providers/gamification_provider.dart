import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/gamification_models.dart';
import '../network/dio_client.dart';
import '../providers/auth_provider.dart';
import '../providers/health_profile_provider.dart';
import '../providers/meal_checkin_provider.dart';
import '../services/profile_health_insights.dart';
import '../services/step_tracker_service.dart';

dynamic _unwrapData(dynamic raw) {
  if (raw is Map && raw['data'] != null) return raw['data'];
  return raw;
}

({int currentStreak, int bestStreak}) _computeStreaks(
  List<dynamic> history,
  int todaySteps,
  int stepGoal,
) {
  final goal = stepGoal > 0 ? stepGoal : 10000;
  final now = DateTime.now();
  final todayKey =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  final map = <String, int>{};
  for (final item in history) {
    final dt = item.date as DateTime;
    final key =
        '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    map[key] = item.steps as int;
  }
  if ((map[todayKey] ?? 0) < todaySteps) {
    map[todayKey] = todaySteps;
  }

  var currentStreak = 0;
  for (var offset = 0; offset < 365; offset++) {
    final d = now.subtract(Duration(days: offset));
    final key =
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final steps = map[key] ?? 0;
    if (steps >= goal) {
      currentStreak++;
    } else if (offset == 0) {
      // Today hasn't reached goal yet; check if yesterday's streak is active
      continue;
    } else {
      break;
    }
  }

  final sortedKeys = map.keys.toList()..sort();
  var bestStreak = 0;
  var running = 0;
  DateTime? prevDate;
  for (final k in sortedKeys) {
    final steps = map[k] ?? 0;
    final dt = DateTime.tryParse(k);
    if (dt == null) continue;
    if (steps >= goal) {
      if (prevDate != null && dt.difference(prevDate).inDays == 1) {
        running++;
      } else {
        running = 1;
      }
      if (running > bestStreak) bestStreak = running;
      prevDate = dt;
    } else {
      running = 0;
      prevDate = dt;
    }
  }

  return (
    currentStreak: currentStreak,
    bestStreak: math.max(bestStreak, currentStreak),
  );
}

String _titleForLevel(int level) {
  if (level >= 20) return 'Apex Legend';
  if (level >= 12) return 'Trailblazer';
  if (level >= 6) return 'Stride Seeker';
  if (level >= 2) return 'Active Walker';
  return 'Novice Walker';
}

final gamificationStatsProvider = FutureProvider<UserGamificationData>((ref) async {
  final user = ref.watch(authProvider).valueOrNull;
  final dio = ref.watch(dioClientProvider);

  // Watch live profile, weight, meal, and step data so achievements react immediately
  final profile = ref.watch(healthProfileProvider).valueOrNull;
  final weightLogs = ref.watch(weightHistoryProvider).valueOrNull ?? const [];
  final mealState = ref.watch(mealCheckinProvider);
  final stepState = ref.watch(stepTrackerProvider);
  final history = ref.watch(activityHistoryProvider(3650)).valueOrNull ?? const [];

  final now = DateTime.now();
  final hasTodayInHistory = history.any((d) =>
      d.date.year == now.year &&
      d.date.month == now.month &&
      d.date.day == now.day);
  final totalSteps = history.fold<int>(0, (s, d) => s + d.steps) +
      (hasTodayInHistory ? 0 : stepState.todaySteps);
  final goalMetDays = history.where((d) => d.steps >= stepState.stepGoal).length +
      (!hasTodayInHistory && stepState.todaySteps >= stepState.stepGoal ? 1 : 0);

  // Profile-driven XP bonuses
  int profileBonusXp = 0;
  if (profile != null) {
    if (profile.heightCm > 0 &&
        profile.currentWeightKg > 0 &&
        profile.dateOfBirth != null) {
      profileBonusXp += 75;
    }
    if (profile.targetWeightKg > 0 &&
        (profile.currentWeightKg - profile.targetWeightKg).abs() <= 0.5) {
      profileBonusXp += 150;
    }
    final bmi = ProfileHealthInsights.bmi(
        profile.currentWeightKg, profile.heightCm);
    if (bmi >= 18.5 && bmi < 25) {
      profileBonusXp += 50;
    }
  }
  profileBonusXp += math.min(weightLogs.length * 25, 250);
  final loggedMealDays =
      mealState.historyByDate.values.where((slots) => slots.isNotEmpty).length;
  profileBonusXp += math.min(loggedMealDays * 15, 150);

  final localTotalXp = (totalSteps ~/ 25) + goalMetDays * 100 + profileBonusXp;
  const xpPerLevel = 500;
  final localLevel = (localTotalXp ~/ xpPerLevel) + 1;
  final localCurrentXp = localTotalXp % xpPerLevel;
  final streaks = _computeStreaks(history, stepState.todaySteps, stepState.stepGoal);

  if (user != null && !user.isGuest) {
    try {
      final response = await dio.get('/gamification/stats');
      final payload = _unwrapData(response.data);
      if (payload is Map) {
        final remote =
            UserGamificationData.fromJson(Map<String, dynamic>.from(payload));
        final mergedLevel = math.max(remote.level, localLevel);
        final useLocalProgress = localLevel > remote.level ||
            (localLevel == remote.level && localCurrentXp > remote.currentXp);
        return UserGamificationData(
          level: mergedLevel,
          currentXp: useLocalProgress ? localCurrentXp : remote.currentXp,
          nextLevelXp: useLocalProgress ? xpPerLevel : remote.nextLevelXp,
          coins: math.max(remote.coins, localTotalXp ~/ 10),
          currentStreak: math.max(remote.currentStreak, streaks.currentStreak),
          bestStreak: math.max(remote.bestStreak, streaks.bestStreak),
          title: _titleForLevel(mergedLevel),
          profileFrame: mergedLevel >= 8 ? 'frame_gold' : 'frame_bronze',
          avatarConfig: remote.avatarConfig,
        );
      }
    } catch (_) {}
  }

  return UserGamificationData(
    level: localLevel,
    currentXp: localCurrentXp,
    nextLevelXp: xpPerLevel,
    coins: localTotalXp ~/ 10,
    currentStreak: streaks.currentStreak,
    bestStreak: streaks.bestStreak,
    title: _titleForLevel(localLevel),
    profileFrame: localLevel >= 8 ? 'frame_gold' : 'frame_bronze',
  );
});

final dailyQuestsProvider = FutureProvider<List<DailyQuestItem>>((ref) async {
  ref.watch(authProvider);
  final dio = ref.watch(dioClientProvider);
  try {
    final response = await dio.get('/gamification/quests');
    final list = _unwrapData(response.data) as List<dynamic>;
    return list.map((e) => DailyQuestItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  } catch (_) {
    return const [
      DailyQuestItem(
        id: 'q-1',
        title: 'Morning Momentum',
        description: 'Walk 2,000 steps before 12:00 PM',
        target: 2000,
        current: 2000,
        isCompleted: true,
        isClaimed: false,
        rewardXp: 50,
        rewardCoins: 15,
      ),
      DailyQuestItem(
        id: 'q-2',
        title: 'Brisk Break',
        description: 'Log a 10-minute active continuous walk',
        target: 10,
        current: 8,
        isCompleted: false,
        isClaimed: false,
        rewardXp: 40,
        rewardCoins: 10,
      ),
      DailyQuestItem(
        id: 'q-3',
        title: 'Beat Yesterday',
        description: 'Surpass yesterday’s step total (8,450)',
        target: 8451,
        current: 8450,
        isCompleted: false,
        isClaimed: false,
        rewardXp: 80,
        rewardCoins: 25,
      ),
    ];
  }
});

final badgesProvider = FutureProvider<List<BadgeItem>>((ref) async {
  final user = ref.watch(authProvider).valueOrNull;
  final dio = ref.watch(dioClientProvider);

  final profile = ref.watch(healthProfileProvider).valueOrNull;
  final weightLogs = ref.watch(weightHistoryProvider).valueOrNull ?? const [];
  final mealState = ref.watch(mealCheckinProvider);
  final stepState = ref.watch(stepTrackerProvider);
  final history = ref.watch(activityHistoryProvider(3650)).valueOrNull ?? const [];

  final now = DateTime.now();
  final hasTodayInHistory = history.any((d) =>
      d.date.year == now.year &&
      d.date.month == now.month &&
      d.date.day == now.day);

  final maxSteps = history.fold<int>(
      stepState.todaySteps, (m, d) => d.steps > m ? d.steps : m);
  final totalSteps = history.fold<int>(0, (s, d) => s + d.steps) +
      (hasTodayInHistory ? 0 : stepState.todaySteps);
  final totalKm = (history.fold<double>(0, (s, d) => s + d.distanceMeters) / 1000) +
      (hasTodayInHistory ? 0 : stepState.distanceKm);
  final streaks = _computeStreaks(history, stepState.todaySteps, stepState.stepGoal);

  final profileComplete = profile != null &&
      profile.heightCm > 0 &&
      profile.currentWeightKg > 0 &&
      profile.dateOfBirth != null;
  final targetReached = profile != null &&
      profile.targetWeightKg > 0 &&
      (profile.currentWeightKg - profile.targetWeightKg).abs() <= 0.5;
  final hasFullMealDay =
      mealState.historyByDate.values.any((slots) => slots.length >= 3);

  final localBadges = <BadgeItem>[
    BadgeItem(
      id: 'b-profile',
      name: 'Profile Ready',
      description: 'Complete your height, weight & age in your profile',
      unlocked: profileComplete,
      icon: 'verified_user',
    ),
    BadgeItem(
      id: 'b-1',
      name: 'First Steps',
      description: 'Log your first 1,000 steps in a day',
      unlocked: maxSteps >= 1000,
      icon: 'directions_walk',
    ),
    BadgeItem(
      id: 'b-2',
      name: 'First 5K',
      description: 'Crush 5,000 steps in a single day',
      unlocked: maxSteps >= 5000,
      icon: 'bolt',
    ),
    BadgeItem(
      id: 'b-3',
      name: '10K Warrior',
      description: 'Reach 10,000 steps in a single day',
      unlocked: maxSteps >= 10000,
      icon: 'military_tech',
    ),
    BadgeItem(
      id: 'b-goal',
      name: 'Goal Crusher',
      description: 'Hit your daily step goal (${stepState.stepGoal} steps)',
      unlocked: streaks.bestStreak >= 1,
      icon: 'flag',
    ),
    BadgeItem(
      id: 'b-4',
      name: '3-Day Streak',
      description: 'Meet your daily step goal 3 days in a row',
      unlocked: streaks.bestStreak >= 3,
      icon: 'local_fire_department',
    ),
    BadgeItem(
      id: 'b-weight',
      name: 'Weight Tracker',
      description: 'Log a weight check-in to track your body progress',
      unlocked: weightLogs.isNotEmpty,
      icon: 'scale',
    ),
    BadgeItem(
      id: 'b-target',
      name: 'Target Reached',
      description: profile != null
          ? 'Reach your ${profile.targetWeightKg.toStringAsFixed(1)} kg target weight'
          : 'Reach your profile target weight',
      unlocked: targetReached,
      icon: 'emoji_events',
    ),
    BadgeItem(
      id: 'b-meal',
      name: 'Meal Mindful',
      description: 'Log 3 or more meals in a single day',
      unlocked: hasFullMealDay,
      icon: 'restaurant',
    ),
    BadgeItem(
      id: 'b-5',
      name: '25K Explorer',
      description: 'Walk 25 km in total distance',
      unlocked: totalKm >= 25,
      icon: 'emoji_events',
    ),
    BadgeItem(
      id: 'b-6',
      name: 'Centurion',
      description: 'Log 100,000 cumulative steps',
      unlocked: totalSteps >= 100000,
      icon: 'military_tech',
    ),
  ];

  if (user != null && !user.isGuest) {
    try {
      final response = await dio.get('/gamification/badges');
      final list = _unwrapData(response.data) as List<dynamic>;
      final remoteBadges = list
          .map((e) => BadgeItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final remoteById = {for (final b in remoteBadges) b.id: b};
      final merged = localBadges.map((local) {
        final remote = remoteById[local.id];
        if (remote == null) return local;
        return BadgeItem(
          id: local.id,
          name: local.name,
          description: local.description,
          unlocked: local.unlocked || remote.unlocked,
          icon: local.icon,
        );
      }).toList();
      return merged;
    } catch (_) {}
  }

  return localBadges;
});

final virtualJourneyProvider = FutureProvider<VirtualJourneyData>((ref) async {
  ref.watch(authProvider);
  final dio = ref.watch(dioClientProvider);
  try {
    final response = await dio.get('/gamification/journey');
    final payload = _unwrapData(response.data);
    return VirtualJourneyData.fromJson(Map<String, dynamic>.from(payload as Map));
  } catch (_) {
    return const VirtualJourneyData(
      journeyName: 'Virtual Trek Across India',
      totalDistanceKm: 3200,
      completedDistanceKm: 428.5,
      currentCheckpoint: 'Jaipur Fortresses',
      nextCheckpoint: 'Agra Taj Overlook',
      progressPercent: 13.4,
      checkpoints: [
        CheckpointItem(name: 'Kashmir Foothills', distanceKm: 0, reached: true),
        CheckpointItem(name: 'Amritsar Gateway', distanceKm: 180, reached: true),
        CheckpointItem(name: 'Jaipur Fortresses', distanceKm: 420, reached: true),
        CheckpointItem(name: 'Agra Taj Overlook', distanceKm: 660, reached: false),
        CheckpointItem(name: 'Varanasi Ghats', distanceKm: 1200, reached: false),
        CheckpointItem(name: 'Kolkata Bridges', distanceKm: 1850, reached: false),
        CheckpointItem(name: 'Kanyakumari Coast', distanceKm: 3200, reached: false),
      ],
    );
  }
});
