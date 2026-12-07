import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/gamification_models.dart';
import '../network/dio_client.dart';
import '../providers/auth_provider.dart';
import '../providers/health_profile_provider.dart';
import '../services/step_tracker_service.dart';

dynamic _unwrapData(dynamic raw) {
  if (raw is Map && raw['data'] != null) return raw['data'];
  return raw;
}

final gamificationStatsProvider = FutureProvider<UserGamificationData>((ref) async {
  final user = ref.watch(authProvider).valueOrNull;
  final dio = ref.watch(dioClientProvider);

  if (user != null && !user.isGuest) {
    try {
      final response = await dio.get('/gamification/stats');
      final payload = _unwrapData(response.data);
      if (payload is Map) {
        return UserGamificationData.fromJson(Map<String, dynamic>.from(payload));
      }
    } catch (_) {}
  }

  // Dynamic fallback computed from current user's local activity
  final stepState = ref.watch(stepTrackerProvider);
  final history = ref.watch(activityHistoryProvider(3650)).valueOrNull ?? const [];
  final totalSteps = history.fold<int>(0, (s, d) => s + d.steps) +
      (history.isEmpty ? stepState.todaySteps : 0);
  final goalMetDays = history.where((d) => d.steps >= stepState.stepGoal).length;
  final totalXp = (totalSteps ~/ 25) + goalMetDays * 100;
  const xpPerLevel = 500;
  final level = (totalXp ~/ xpPerLevel) + 1;
  final currentXp = totalXp % xpPerLevel;
  final title = level >= 20
      ? 'Apex Legend'
      : level >= 12
          ? 'Trailblazer'
          : level >= 6
              ? 'Stride Seeker'
              : level >= 2
                  ? 'Active Walker'
                  : 'Novice Walker';

  return UserGamificationData(
    level: level,
    currentXp: currentXp,
    nextLevelXp: xpPerLevel,
    coins: totalXp ~/ 10,
    currentStreak: stepState.todaySteps >= stepState.stepGoal ? 1 : 0,
    bestStreak: goalMetDays,
    title: title,
    profileFrame: level >= 8 ? 'frame_gold' : 'frame_bronze',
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
  if (user != null && !user.isGuest) {
    try {
      final response = await dio.get('/gamification/badges');
      final list = _unwrapData(response.data) as List<dynamic>;
      return list.map((e) => BadgeItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    } catch (_) {}
  }

  final stepState = ref.watch(stepTrackerProvider);
  final history = ref.watch(activityHistoryProvider(3650)).valueOrNull ?? const [];
  final maxSteps = history.fold<int>(
      stepState.todaySteps, (m, d) => d.steps > m ? d.steps : m);
  final totalSteps = history.fold<int>(0, (s, d) => s + d.steps) +
      (history.isEmpty ? stepState.todaySteps : 0);
  final totalKm = history.fold<double>(0, (s, d) => s + d.distanceMeters) / 1000;
  final goalDays = history.where((d) => d.steps >= stepState.stepGoal).length;

  return [
    BadgeItem(id: 'b-1', name: 'First Steps', description: 'Log your first 1,000 steps in a day', unlocked: maxSteps >= 1000, icon: 'directions_walk'),
    BadgeItem(id: 'b-2', name: 'First 5K', description: 'Crush 5,000 steps in a single day', unlocked: maxSteps >= 5000, icon: 'bolt'),
    BadgeItem(id: 'b-3', name: '10K Warrior', description: 'Reach 10,000 steps in a single day', unlocked: maxSteps >= 10000, icon: 'military_tech'),
    BadgeItem(id: 'b-4', name: '3-Day Streak', description: 'Meet your daily step goal 3 days in a row', unlocked: goalDays >= 3, icon: 'local_fire_department'),
    BadgeItem(id: 'b-5', name: '25K Explorer', description: 'Walk 25 km in total distance', unlocked: totalKm >= 25, icon: 'emoji_events'),
    BadgeItem(id: 'b-6', name: 'Centurion', description: 'Log 100,000 cumulative steps', unlocked: totalSteps >= 100000, icon: 'military_tech'),
  ];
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
