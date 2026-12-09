class FitnessChallengeItem {
  final String id;
  final String title;
  final String description;
  final String type;
  final double target;
  final double currentProgress;
  final bool isCompleted;
  final int rewardXp;
  final int rewardCoins;
  final String category;
  final int participantsCount;
  final String unit;

  const FitnessChallengeItem({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.target,
    required this.currentProgress,
    required this.isCompleted,
    required this.rewardXp,
    required this.rewardCoins,
    required this.category,
    required this.participantsCount,
    this.unit = 'steps',
  });

  double get progressRatio =>
      target > 0 ? (currentProgress / target).clamp(0.0, 1.0) : 0.0;

  factory FitnessChallengeItem.fromJson(Map<String, dynamic> json) => FitnessChallengeItem(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        type: json['type'] as String,
        target: (json['target'] as num).toDouble(),
        currentProgress: (json['currentProgress'] as num).toDouble(),
        isCompleted: json['isCompleted'] as bool? ?? false,
        rewardXp: json['rewardXp'] as int? ?? 100,
        rewardCoins: json['rewardCoins'] as int? ?? 20,
        category: json['category'] as String? ?? 'DAILY',
        participantsCount: json['participantsCount'] as int? ?? 100,
        unit: json['unit'] as String? ?? 'steps',
      );
}
