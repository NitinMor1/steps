class FriendItem {
  final String id;
  final String name;
  final String? avatarUrl;
  final int level;
  final String title;
  final int todaySteps;
  final int streak;
  final String lastActive;

  const FriendItem({
    required this.id,
    required this.name,
    this.avatarUrl,
    required this.level,
    required this.title,
    required this.todaySteps,
    required this.streak,
    required this.lastActive,
  });

  factory FriendItem.fromJson(Map<String, dynamic> json) => FriendItem(
        id: json['id'] as String,
        name: json['name'] as String,
        avatarUrl: json['avatarUrl'] as String?,
        level: json['level'] as int? ?? 1,
        title: json['title'] as String? ?? 'Walker',
        todaySteps: json['todaySteps'] as int? ?? 0,
        streak: json['streak'] as int? ?? 0,
        lastActive: json['lastActive'] as String? ?? 'Recently',
      );
}

class GroupLeaderboardEntry {
  final int rank;
  final String name;
  final int steps;
  final bool isYou;
  final int level;
  final String? avatarUrl;

  const GroupLeaderboardEntry({
    required this.rank,
    required this.name,
    required this.steps,
    required this.isYou,
    required this.level,
    this.avatarUrl,
  });

  factory GroupLeaderboardEntry.fromJson(Map<String, dynamic> json) => GroupLeaderboardEntry(
        rank: json['rank'] as int,
        name: json['name'] as String,
        steps: json['steps'] as int,
        isYou: json['isYou'] as bool? ?? false,
        level: json['level'] as int? ?? 1,
        avatarUrl: json['avatarUrl'] as String?,
      );
}

class GroupBattleTeam {
  final String id;
  final String name;
  final int weeklySteps;
  final String mvp;
  final String badge;

  const GroupBattleTeam({
    required this.id,
    required this.name,
    required this.weeklySteps,
    required this.mvp,
    required this.badge,
  });

  factory GroupBattleTeam.fromJson(Map<String, dynamic> json) => GroupBattleTeam(
        id: json['id'] as String,
        name: json['name'] as String,
        weeklySteps: json['weeklySteps'] as int? ?? 0,
        mvp: json['mvp'] as String? ?? '',
        badge: json['badge'] as String? ?? '',
      );
}

class GroupBattleData {
  final String id;
  final String title;
  final String status;
  final int endsInHours;
  final GroupBattleTeam teamA;
  final GroupBattleTeam teamB;
  final String userTeam;
  final int stepDifference;
  final int rewardXp;
  final String rewardBadge;

  const GroupBattleData({
    required this.id,
    required this.title,
    required this.status,
    required this.endsInHours,
    required this.teamA,
    required this.teamB,
    required this.userTeam,
    required this.stepDifference,
    required this.rewardXp,
    required this.rewardBadge,
  });

  factory GroupBattleData.fromJson(Map<String, dynamic> json) => GroupBattleData(
        id: json['id'] as String,
        title: json['title'] as String,
        status: json['status'] as String,
        endsInHours: json['endsInHours'] as int? ?? 24,
        teamA: GroupBattleTeam.fromJson(json['teamA'] as Map<String, dynamic>),
        teamB: GroupBattleTeam.fromJson(json['teamB'] as Map<String, dynamic>),
        userTeam: json['userTeam'] as String? ?? 'teamA',
        stepDifference: json['stepDifference'] as int? ?? 0,
        rewardXp: json['rewardXp'] as int? ?? 500,
        rewardBadge: json['rewardBadge'] as String? ?? 'Trophy',
      );
}

class CommunityGroupItem {
  final String id;
  final String name;
  final String? description;
  final String inviteCode;
  final bool isPrivate;
  final int weeklySteps;
  final int totalTrophies;
  final int membersCount;
  final bool isUserMember;

  const CommunityGroupItem({
    required this.id,
    required this.name,
    this.description,
    required this.inviteCode,
    required this.isPrivate,
    required this.weeklySteps,
    required this.totalTrophies,
    required this.membersCount,
    required this.isUserMember,
  });

  factory CommunityGroupItem.fromJson(Map<String, dynamic> json) => CommunityGroupItem(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        inviteCode: json['inviteCode'] as String,
        isPrivate: json['isPrivate'] as bool? ?? false,
        weeklySteps: json['weeklySteps'] as int? ?? 0,
        totalTrophies: json['totalTrophies'] as int? ?? 0,
        membersCount: json['membersCount'] as int? ?? 1,
        isUserMember: json['isUserMember'] as bool? ?? true,
      );
}
