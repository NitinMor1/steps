import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/gamification_models.dart';
import '../network/dio_client.dart';

final gamificationStatsProvider = FutureProvider<UserGamificationData>((ref) async {
  final dio = ref.watch(dioClientProvider);
  try {
    final response = await dio.get('/gamification/stats');
    return UserGamificationData.fromJson(response.data as Map<String, dynamic>);
  } catch (_) {
    return const UserGamificationData(
      level: 12,
      currentXp: 3450,
      nextLevelXp: 5000,
      coins: 480,
      currentStreak: 7,
      bestStreak: 14,
      title: 'Trailblazer',
      profileFrame: 'frame_gold',
      avatarConfig: {'skin': 'classic', 'outfit': 'cyber_runner'},
    );
  }
});

final dailyQuestsProvider = FutureProvider<List<DailyQuestItem>>((ref) async {
  final dio = ref.watch(dioClientProvider);
  try {
    final response = await dio.get('/gamification/quests');
    final list = response.data as List<dynamic>;
    return list.map((e) => DailyQuestItem.fromJson(e as Map<String, dynamic>)).toList();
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
  final dio = ref.watch(dioClientProvider);
  try {
    final response = await dio.get('/gamification/badges');
    final list = response.data as List<dynamic>;
    return list.map((e) => BadgeItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    return const [
      BadgeItem(id: 'b-1', name: 'First 5K', description: 'Crushed your first 5,000 daily steps', unlocked: true, icon: 'directions_walk'),
      BadgeItem(id: 'b-2', name: '10K Warrior', description: 'Reached 10,000 steps in a single day', unlocked: true, icon: 'military_tech'),
      BadgeItem(id: 'b-3', name: '7-Day Streak', description: 'Met your daily step goal 7 days in a row', unlocked: true, icon: 'local_fire_department'),
      BadgeItem(id: 'b-4', name: 'Night Walker', description: 'Logged 3,000 steps after 8:00 PM', unlocked: true, icon: 'bedtime'),
      BadgeItem(id: 'b-5', name: 'Battle Victor', description: 'Won a weekly group battle with your squad', unlocked: true, icon: 'emoji_events'),
      BadgeItem(id: 'b-6', name: 'Weekend Beast', description: 'Walked 20,000 steps across Saturday & Sunday', unlocked: false, icon: 'bolt'),
    ];
  }
});

final virtualJourneyProvider = FutureProvider<VirtualJourneyData>((ref) async {
  final dio = ref.watch(dioClientProvider);
  try {
    final response = await dio.get('/gamification/journey');
    return VirtualJourneyData.fromJson(response.data as Map<String, dynamic>);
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
