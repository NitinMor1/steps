class FriendItem {
  final String id;
  final String name;
  final String? avatarUrl;
  final int level;
  final String title;
  final int todaySteps;
  final int weeklySteps;
  final int dailyGoal;
  final double progress;
  final int streak;
  final String? todayActivityId;
  final String lastActive;

  const FriendItem({
    required this.id,
    required this.name,
    this.avatarUrl,
    required this.level,
    required this.title,
    required this.todaySteps,
    this.weeklySteps = 0,
    this.dailyGoal = 10000,
    this.progress = 0,
    required this.streak,
    this.todayActivityId,
    required this.lastActive,
  });

  factory FriendItem.fromJson(Map<String, dynamic> json) => FriendItem(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Walker',
        avatarUrl: json['avatarUrl'] as String?,
        level: (json['level'] as num?)?.toInt() ?? 1,
        title: json['title'] as String? ?? 'Walker',
        todaySteps: (json['todaySteps'] as num?)?.toInt() ?? 0,
        weeklySteps: (json['weeklySteps'] as num?)?.toInt() ?? 0,
        dailyGoal: (json['dailyGoal'] as num?)?.toInt() ?? 10000,
        progress: (json['progress'] as num?)?.toDouble() ?? 0.0,
        streak: (json['streak'] as num?)?.toInt() ?? 0,
        todayActivityId: json['todayActivityId'] as String?,
        lastActive: json['lastActive'] as String? ?? 'Recently',
      );
}

class FriendRequestItem {
  final String requestId;
  final String userId;
  final String name;
  final String? avatarUrl;
  final int level;
  final String title;

  const FriendRequestItem({
    required this.requestId,
    required this.userId,
    required this.name,
    this.avatarUrl,
    required this.level,
    required this.title,
  });

  factory FriendRequestItem.fromJson(Map<String, dynamic> json) =>
      FriendRequestItem(
        requestId: json['requestId'] as String,
        userId: json['userId'] as String,
        name: json['name'] as String? ?? 'Walker',
        avatarUrl: json['avatarUrl'] as String?,
        level: (json['level'] as num?)?.toInt() ?? 1,
        title: json['title'] as String? ?? 'Walker',
      );
}

class FriendRequestsBundle {
  final List<FriendRequestItem> incoming;
  final List<FriendRequestItem> outgoing;

  const FriendRequestsBundle({
    required this.incoming,
    required this.outgoing,
  });

  factory FriendRequestsBundle.fromJson(Map<String, dynamic> json) =>
      FriendRequestsBundle(
        incoming: (json['incoming'] as List<dynamic>? ?? const [])
            .map((e) => FriendRequestItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        outgoing: (json['outgoing'] as List<dynamic>? ?? const [])
            .map((e) => FriendRequestItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class UserSearchItem {
  final String id;
  final String name;
  final String? avatarUrl;
  final int level;
  final String title;
  final int todaySteps;
  final String friendshipStatus;
  final String? requestId;

  const UserSearchItem({
    required this.id,
    required this.name,
    this.avatarUrl,
    required this.level,
    required this.title,
    required this.todaySteps,
    required this.friendshipStatus,
    this.requestId,
  });

  factory UserSearchItem.fromJson(Map<String, dynamic> json) => UserSearchItem(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Walker',
        avatarUrl: json['avatarUrl'] as String?,
        level: (json['level'] as num?)?.toInt() ?? 1,
        title: json['title'] as String? ?? 'Walker',
        todaySteps: (json['todaySteps'] as num?)?.toInt() ?? 0,
        friendshipStatus: json['friendshipStatus'] as String? ?? 'NONE',
        requestId: json['requestId'] as String?,
      );
}

class GroupLeaderboardEntry {
  final int rank;
  final String userId;
  final String name;
  final int steps;
  final bool isYou;
  final int level;
  final String title;
  final int streak;
  final int dailyGoal;
  final String? avatarUrl;

  const GroupLeaderboardEntry({
    required this.rank,
    this.userId = '',
    required this.name,
    required this.steps,
    required this.isYou,
    required this.level,
    this.title = 'Walker',
    this.streak = 0,
    this.dailyGoal = 10000,
    this.avatarUrl,
  });

  factory GroupLeaderboardEntry.fromJson(Map<String, dynamic> json) =>
      GroupLeaderboardEntry(
        rank: (json['rank'] as num?)?.toInt() ?? 1,
        userId: json['userId'] as String? ?? '',
        name: json['name'] as String? ?? 'Walker',
        steps: (json['steps'] as num?)?.toInt() ?? 0,
        isYou: json['isYou'] as bool? ?? false,
        level: (json['level'] as num?)?.toInt() ?? 1,
        title: json['title'] as String? ?? 'Walker',
        streak: (json['streak'] as num?)?.toInt() ?? 0,
        dailyGoal: (json['dailyGoal'] as num?)?.toInt() ?? 10000,
        avatarUrl: json['avatarUrl'] as String?,
      );
}

class LeaderboardResponse {
  final String scope;
  final String period;
  final String? groupName;
  final int totalParticipants;
  final String leaderGapText;
  final GroupLeaderboardEntry? myEntry;
  final List<GroupLeaderboardEntry> entries;

  const LeaderboardResponse({
    required this.scope,
    required this.period,
    this.groupName,
    required this.totalParticipants,
    required this.leaderGapText,
    this.myEntry,
    required this.entries,
  });

  factory LeaderboardResponse.fromJson(Map<String, dynamic> json) =>
      LeaderboardResponse(
        scope: json['scope'] as String? ?? 'global',
        period: json['period'] as String? ?? 'week',
        groupName: json['groupName'] as String?,
        totalParticipants: (json['totalParticipants'] as num?)?.toInt() ?? 0,
        leaderGapText: json['leaderGapText'] as String? ?? '',
        myEntry: json['myEntry'] != null
            ? GroupLeaderboardEntry.fromJson(
                json['myEntry'] as Map<String, dynamic>)
            : null,
        entries: (json['entries'] as List<dynamic>? ?? const [])
            .map((e) =>
                GroupLeaderboardEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class GroupMemberItem {
  final String userId;
  final String name;
  final String? avatarUrl;
  final int level;
  final String title;
  final String role;
  final int todaySteps;
  final int weeklySteps;
  final int dailyGoal;
  final double progress;
  final int streak;
  final bool isYou;

  const GroupMemberItem({
    required this.userId,
    required this.name,
    this.avatarUrl,
    required this.level,
    required this.title,
    required this.role,
    required this.todaySteps,
    required this.weeklySteps,
    required this.dailyGoal,
    required this.progress,
    required this.streak,
    required this.isYou,
  });

  factory GroupMemberItem.fromJson(Map<String, dynamic> json) =>
      GroupMemberItem(
        userId: json['userId'] as String,
        name: json['name'] as String? ?? 'Walker',
        avatarUrl: json['avatarUrl'] as String?,
        level: (json['level'] as num?)?.toInt() ?? 1,
        title: json['title'] as String? ?? 'Walker',
        role: json['role'] as String? ?? 'MEMBER',
        todaySteps: (json['todaySteps'] as num?)?.toInt() ?? 0,
        weeklySteps: (json['weeklySteps'] as num?)?.toInt() ?? 0,
        dailyGoal: (json['dailyGoal'] as num?)?.toInt() ?? 10000,
        progress: (json['progress'] as num?)?.toDouble() ?? 0.0,
        streak: (json['streak'] as num?)?.toInt() ?? 0,
        isYou: json['isYou'] as bool? ?? false,
      );
}

class StepRaceParticipant {
  final int rank;
  final String userId;
  final String name;
  final String? avatarUrl;
  final int level;
  final int todaySteps;
  final int weeklySteps;
  final int dailyGoal;
  final double progress;
  final double ratioOfLeader;
  final bool isYou;

  const StepRaceParticipant({
    required this.rank,
    required this.userId,
    required this.name,
    this.avatarUrl,
    required this.level,
    required this.todaySteps,
    required this.weeklySteps,
    required this.dailyGoal,
    required this.progress,
    required this.ratioOfLeader,
    required this.isYou,
  });

  factory StepRaceParticipant.fromJson(Map<String, dynamic> json) =>
      StepRaceParticipant(
        rank: (json['rank'] as num?)?.toInt() ?? 1,
        userId: json['userId'] as String,
        name: json['name'] as String? ?? 'Walker',
        avatarUrl: json['avatarUrl'] as String?,
        level: (json['level'] as num?)?.toInt() ?? 1,
        todaySteps: (json['todaySteps'] as num?)?.toInt() ?? 0,
        weeklySteps: (json['weeklySteps'] as num?)?.toInt() ?? 0,
        dailyGoal: (json['dailyGoal'] as num?)?.toInt() ?? 10000,
        progress: (json['progress'] as num?)?.toDouble() ?? 0.0,
        ratioOfLeader: (json['ratioOfLeader'] as num?)?.toDouble() ?? 0.0,
        isYou: json['isYou'] as bool? ?? false,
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

  factory GroupBattleTeam.fromJson(Map<String, dynamic> json) =>
      GroupBattleTeam(
        id: json['id'] as String,
        name: json['name'] as String,
        weeklySteps: (json['weeklySteps'] as num?)?.toInt() ?? 0,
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

  factory GroupBattleData.fromJson(Map<String, dynamic> json) =>
      GroupBattleData(
        id: json['id'] as String,
        title: json['title'] as String,
        status: json['status'] as String,
        endsInHours: (json['endsInHours'] as num?)?.toInt() ?? 24,
        teamA: GroupBattleTeam.fromJson(json['teamA'] as Map<String, dynamic>),
        teamB: GroupBattleTeam.fromJson(json['teamB'] as Map<String, dynamic>),
        userTeam: json['userTeam'] as String? ?? '',
        stepDifference: (json['stepDifference'] as num?)?.toInt() ?? 0,
        rewardXp: (json['rewardXp'] as num?)?.toInt() ?? 500,
        rewardBadge: json['rewardBadge'] as String? ?? 'Trophy',
      );
}

class ActiveBattlesPayload {
  final String raceTitle;
  final List<StepRaceParticipant> raceStandings;
  final GroupBattleData? groupBattle;
  final bool hasGroups;

  const ActiveBattlesPayload({
    required this.raceTitle,
    required this.raceStandings,
    this.groupBattle,
    required this.hasGroups,
  });

  factory ActiveBattlesPayload.fromJson(Map<String, dynamic> json) =>
      ActiveBattlesPayload(
        raceTitle: json['raceTitle'] as String? ?? 'Step Race',
        raceStandings: (json['raceStandings'] as List<dynamic>? ?? const [])
            .map((e) => StepRaceParticipant.fromJson(e as Map<String, dynamic>))
            .toList(),
        groupBattle: json['groupBattle'] != null
            ? GroupBattleData.fromJson(
                json['groupBattle'] as Map<String, dynamic>)
            : null,
        hasGroups: json['hasGroups'] as bool? ?? false,
      );
}

class CommunityGroupItem {
  final String id;
  final String name;
  final String? description;
  final String inviteCode;
  final bool isPrivate;
  final int todaySteps;
  final int weeklySteps;
  final int totalTrophies;
  final int membersCount;
  final bool isUserMember;
  final String role;
  final String leaderName;
  final int leaderSteps;

  const CommunityGroupItem({
    required this.id,
    required this.name,
    this.description,
    required this.inviteCode,
    required this.isPrivate,
    this.todaySteps = 0,
    required this.weeklySteps,
    required this.totalTrophies,
    required this.membersCount,
    required this.isUserMember,
    this.role = 'MEMBER',
    this.leaderName = '—',
    this.leaderSteps = 0,
  });

  factory CommunityGroupItem.fromJson(Map<String, dynamic> json) =>
      CommunityGroupItem(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        inviteCode: json['inviteCode'] as String,
        isPrivate: json['isPrivate'] as bool? ?? false,
        todaySteps: (json['todaySteps'] as num?)?.toInt() ?? 0,
        weeklySteps: (json['weeklySteps'] as num?)?.toInt() ?? 0,
        totalTrophies: (json['totalTrophies'] as num?)?.toInt() ?? 0,
        membersCount: (json['membersCount'] as num?)?.toInt() ?? 1,
        isUserMember: json['isUserMember'] as bool? ?? true,
        role: json['role'] as String? ?? 'MEMBER',
        leaderName: json['leaderName'] as String? ?? '—',
        leaderSteps: (json['leaderSteps'] as num?)?.toInt() ?? 0,
      );
}
