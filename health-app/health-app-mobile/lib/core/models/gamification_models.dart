class UserGamificationData {
  final int level;
  final int currentXp;
  final int nextLevelXp;
  final int coins;
  final int currentStreak;
  final int bestStreak;
  final String title;
  final String profileFrame;
  final Map<String, dynamic>? avatarConfig;

  const UserGamificationData({
    required this.level,
    required this.currentXp,
    required this.nextLevelXp,
    required this.coins,
    required this.currentStreak,
    required this.bestStreak,
    required this.title,
    required this.profileFrame,
    this.avatarConfig,
  });

  double get xpProgress => (currentXp / nextLevelXp).clamp(0.0, 1.0);

  factory UserGamificationData.fromJson(Map<String, dynamic> json) => UserGamificationData(
        level: json['level'] as int? ?? 1,
        currentXp: json['currentXp'] as int? ?? 0,
        nextLevelXp: json['nextLevelXp'] as int? ?? 1000,
        coins: json['coins'] as int? ?? 0,
        currentStreak: json['currentStreak'] as int? ?? 0,
        bestStreak: json['bestStreak'] as int? ?? 0,
        title: json['title'] as String? ?? 'Walker',
        profileFrame: json['profileFrame'] as String? ?? 'frame_bronze',
        avatarConfig: json['avatarConfig'] as Map<String, dynamic>?,
      );
}

class DailyQuestItem {
  final String id;
  final String title;
  final String description;
  final double target;
  final double current;
  final bool isCompleted;
  final bool isClaimed;
  final int rewardXp;
  final int rewardCoins;

  const DailyQuestItem({
    required this.id,
    required this.title,
    required this.description,
    required this.target,
    required this.current,
    required this.isCompleted,
    required this.isClaimed,
    required this.rewardXp,
    required this.rewardCoins,
  });

  double get progressRatio => (current / target).clamp(0.0, 1.0);

  factory DailyQuestItem.fromJson(Map<String, dynamic> json) => DailyQuestItem(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        target: (json['target'] as num).toDouble(),
        current: (json['current'] as num).toDouble(),
        isCompleted: json['isCompleted'] as bool? ?? false,
        isClaimed: json['isClaimed'] as bool? ?? false,
        rewardXp: json['rewardXp'] as int? ?? 50,
        rewardCoins: json['rewardCoins'] as int? ?? 10,
      );
}

class BadgeItem {
  final String id;
  final String name;
  final String description;
  final bool unlocked;
  final String icon;

  const BadgeItem({
    required this.id,
    required this.name,
    required this.description,
    required this.unlocked,
    required this.icon,
  });

  factory BadgeItem.fromJson(Map<String, dynamic> json) => BadgeItem(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String,
        unlocked: json['unlocked'] as bool? ?? false,
        icon: json['icon'] as String? ?? 'military_tech',
      );
}

class CheckpointItem {
  final String name;
  final double distanceKm;
  final bool reached;

  const CheckpointItem({
    required this.name,
    required this.distanceKm,
    required this.reached,
  });

  factory CheckpointItem.fromJson(Map<String, dynamic> json) => CheckpointItem(
        name: json['name'] as String,
        distanceKm: (json['distanceKm'] as num).toDouble(),
        reached: json['reached'] as bool? ?? false,
      );
}

class VirtualJourneyData {
  final String journeyName;
  final double totalDistanceKm;
  final double completedDistanceKm;
  final String currentCheckpoint;
  final String nextCheckpoint;
  final double progressPercent;
  final List<CheckpointItem> checkpoints;

  const VirtualJourneyData({
    required this.journeyName,
    required this.totalDistanceKm,
    required this.completedDistanceKm,
    required this.currentCheckpoint,
    required this.nextCheckpoint,
    required this.progressPercent,
    required this.checkpoints,
  });

  factory VirtualJourneyData.fromJson(Map<String, dynamic> json) => VirtualJourneyData(
        journeyName: json['journeyName'] as String,
        totalDistanceKm: (json['totalDistanceKm'] as num).toDouble(),
        completedDistanceKm: (json['completedDistanceKm'] as num).toDouble(),
        currentCheckpoint: json['currentCheckpoint'] as String,
        nextCheckpoint: json['nextCheckpoint'] as String,
        progressPercent: (json['progressPercent'] as num).toDouble(),
        checkpoints: (json['checkpoints'] as List<dynamic>)
            .map((e) => CheckpointItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
