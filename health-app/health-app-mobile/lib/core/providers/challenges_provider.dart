import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/challenge_models.dart';
import '../network/dio_client.dart';
import '../services/step_tracker_service.dart';
import 'activity_provider.dart';
import 'auth_provider.dart';
import 'gamification_provider.dart';

final claimedChallengesProvider =
    StateNotifierProvider<ClaimedChallengesNotifier, Set<String>>((ref) {
  final userId = ref.watch(authProvider.select((a) => a.valueOrNull?.id));
  return ClaimedChallengesNotifier(userId);
});

class ClaimedChallengesNotifier extends StateNotifier<Set<String>> {
  final String? _userId;
  ClaimedChallengesNotifier(this._userId) : super(const {}) {
    _load();
  }

  String get _storageKey {
    final now = DateTime.now();
    final day =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return 'claimed_challenges_${_userId ?? 'guest'}_$day';
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_storageKey) ?? const [];
    if (mounted) state = list.toSet();
  }

  Future<void> claim(String challengeId) async {
    if (state.contains(challengeId)) return;
    final next = {...state, challengeId};
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_storageKey, next.toList());
  }
}

final challengesProvider =
    FutureProvider<List<FitnessChallengeItem>>((ref) async {
  ref.watch(authProvider.select((a) => a.valueOrNull?.id));
  final stepState = ref.watch(stepTrackerProvider);
  final history =
      ref.watch(activityHistoryProvider(30)).valueOrNull ?? const [];
  final gamification = ref.watch(gamificationStatsProvider).valueOrNull;

  final todaySteps = stepState.todaySteps;
  final goal = stepState.stepGoal > 0 ? stepState.stepGoal : 10000;
  final todayCalories = stepState.activeCalories;

  // Compute real 7-day and 30-day totals from user's activity history
  final last7 = history.length > 7
      ? history.sublist(history.length - 7)
      : history;
  final weeklySteps = last7.fold<int>(0, (sum, d) => sum + d.steps);
  final monthlySteps = history.fold<int>(0, (sum, d) => sum + d.steps);

  // Compute consecutive goal-met streak ending today (or yesterday)
  int streakDays = 0;
  for (var i = history.length - 1; i >= 0; i--) {
    if (history[i].steps >= goal) {
      streakDays++;
    } else if (i == history.length - 1 && history[i].steps < goal) {
      // Today is still in progress; check previous days
      continue;
    } else {
      break;
    }
  }
  final effectiveStreak =
      (gamification?.currentStreak ?? 0) > streakDays
          ? gamification!.currentStreak
          : streakDays;

  final halfGoal = (goal * 0.5).round();
  final weeklyTarget = goal * 5;
  final monthlyTarget = goal * 20;
  final calTarget = (goal * 0.035).round().clamp(150, 600);

  // Build user-specific challenges strictly from this user's live steps,
  // calories, streak, and 7-day / 30-day history.
  final dynamicChallenges = <FitnessChallengeItem>[
    FitnessChallengeItem(
      id: 'c-half-goal',
      title: 'Quick Kickstart',
      description: 'Reach 50% of your daily step goal ($halfGoal steps) today.',
      type: 'DAILY_HALF',
      target: halfGoal.toDouble(),
      currentProgress: todaySteps.toDouble(),
      isCompleted: todaySteps >= halfGoal,
      rewardXp: 75,
      rewardCoins: 15,
      category: 'DAILY',
      participantsCount: 1420,
      unit: 'steps',
    ),
    FitnessChallengeItem(
      id: 'c-daily-goal',
      title: 'Daily Goal Conqueror',
      description: 'Complete your full $goal-step target for today.',
      type: 'DAILY_GOAL',
      target: goal.toDouble(),
      currentProgress: todaySteps.toDouble(),
      isCompleted: todaySteps >= goal,
      rewardXp: 150,
      rewardCoins: 35,
      category: 'DAILY',
      participantsCount: 890,
      unit: 'steps',
    ),
    FitnessChallengeItem(
      id: 'c-calories',
      title: 'Calorie Torch',
      description: 'Burn $calTarget active kcal today through walking.',
      type: 'DAILY_CALORIES',
      target: calTarget.toDouble(),
      currentProgress: todayCalories,
      isCompleted: todayCalories >= calTarget,
      rewardXp: 100,
      rewardCoins: 25,
      category: 'DAILY',
      participantsCount: 730,
      unit: 'kcal',
    ),
    FitnessChallengeItem(
      id: 'c-streak-7',
      title: '7-Day Streak Master',
      description: 'Hit your daily step goal for 7 consecutive days.',
      type: 'STREAK_7_DAY',
      target: 7,
      currentProgress: effectiveStreak.toDouble(),
      isCompleted: effectiveStreak >= 7,
      rewardXp: 300,
      rewardCoins: 75,
      category: 'STREAK',
      participantsCount: 412,
      unit: 'days',
    ),
    FitnessChallengeItem(
      id: 'c-weekly',
      title: 'Weekly Pace Builder',
      description: 'Walk $weeklyTarget steps over the last 7 days.',
      type: 'WEEKLY_PACE',
      target: weeklyTarget.toDouble(),
      currentProgress: (weeklySteps > todaySteps ? weeklySteps : todaySteps)
          .toDouble(),
      isCompleted: weeklySteps >= weeklyTarget,
      rewardXp: 250,
      rewardCoins: 60,
      category: 'WEEKLY',
      participantsCount: 650,
      unit: 'steps',
    ),
    FitnessChallengeItem(
      id: 'c-monthly',
      title: '30-Day Step Champion',
      description: 'Log $monthlyTarget total steps across a 30-day window.',
      type: 'MONTHLY_CHAMPION',
      target: monthlyTarget.toDouble(),
      currentProgress: (monthlySteps > todaySteps ? monthlySteps : todaySteps)
          .toDouble(),
      isCompleted: monthlySteps >= monthlyTarget,
      rewardXp: 600,
      rewardCoins: 150,
      category: 'MONTHLY',
      participantsCount: 3820,
      unit: 'steps',
    ),
  ];

  // Optionally append any live group/team battle challenges from backend
  final dio = ref.watch(dioClientProvider);
  try {
    final response = await dio.get('/challenges');
    final raw = response.data;
    final list = (raw is Map && raw['data'] is List)
        ? raw['data'] as List<dynamic>
        : (raw as List<dynamic>);
    for (final item in list) {
      final parsed = FitnessChallengeItem.fromJson(
          Map<String, dynamic>.from(item as Map));
      if (parsed.category == 'GROUP' || parsed.type == 'TEAM_BATTLE') {
        dynamicChallenges.add(parsed);
      }
    }
  } catch (_) {}

  return dynamicChallenges;
});
