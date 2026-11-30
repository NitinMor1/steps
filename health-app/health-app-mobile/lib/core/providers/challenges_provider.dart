import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/challenge_models.dart';
import '../network/dio_client.dart';

final challengesProvider = FutureProvider<List<FitnessChallengeItem>>((ref) async {
  final dio = ref.watch(dioClientProvider);
  try {
    final response = await dio.get('/challenges');
    final list = response.data as List<dynamic>;
    return list.map((e) => FitnessChallengeItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    return const [
      FitnessChallengeItem(
        id: 'c-1',
        title: 'Daily 5K Sprint',
        description: 'Walk 5,000 steps today to kickstart movement.',
        type: 'DAILY_5K',
        target: 5000,
        currentProgress: 5000,
        isCompleted: true,
        rewardXp: 75,
        rewardCoins: 15,
        category: 'DAILY',
        participantsCount: 1420,
      ),
      FitnessChallengeItem(
        id: 'c-2',
        title: '10K Warrior',
        description: 'Conquer 10,000 steps and claim your warrior badge.',
        type: 'WARRIOR_10K',
        target: 10000,
        currentProgress: 8450,
        isCompleted: false,
        rewardXp: 150,
        rewardCoins: 30,
        category: 'DAILY',
        participantsCount: 890,
      ),
      FitnessChallengeItem(
        id: 'c-3',
        title: '7-Day Streak Master',
        description: 'Meet your daily step goal 7 days in a row.',
        type: 'STREAK_7_DAY',
        target: 7,
        currentProgress: 6,
        isCompleted: false,
        rewardXp: 300,
        rewardCoins: 75,
        category: 'STREAK',
        participantsCount: 412,
      ),
      FitnessChallengeItem(
        id: 'c-4',
        title: 'Weekend Warrior',
        description: 'Log 20,000 steps across Saturday & Sunday.',
        type: 'WEEKEND_WARRIOR',
        target: 20000,
        currentProgress: 14200,
        isCompleted: false,
        rewardXp: 250,
        rewardCoins: 50,
        category: 'WEEKEND',
        participantsCount: 650,
      ),
      FitnessChallengeItem(
        id: 'c-5',
        title: 'Squad Showdown: Team Battle',
        description: 'The Night Walkers vs Fitness Freaks! Every step counts.',
        type: 'TEAM_BATTLE',
        target: 250000,
        currentProgress: 245000,
        isCompleted: false,
        rewardXp: 500,
        rewardCoins: 120,
        category: 'GROUP',
        participantsCount: 28,
      ),
      FitnessChallengeItem(
        id: 'c-6',
        title: 'Monthly Step Champion',
        description: 'Compete for the highest overall step count this month.',
        type: 'MONTHLY_CHAMPION',
        target: 300000,
        currentProgress: 184500,
        isCompleted: false,
        rewardXp: 1000,
        rewardCoins: 300,
        category: 'GLOBAL',
        participantsCount: 3820,
      ),
    ];
  }
});
