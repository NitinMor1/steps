import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/social_models.dart';
import '../network/dio_client.dart';

final friendsProvider = FutureProvider<List<FriendItem>>((ref) async {
  final dio = ref.watch(dioClientProvider);
  try {
    final response = await dio.get('/social/friends');
    final list = response.data as List<dynamic>;
    return list.map((e) => FriendItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    // Fallback default mock data for smooth offline/guest experience
    return [
      const FriendItem(id: 'f-1', name: 'Rahul', avatarUrl: null, level: 14, title: 'Speed Demon', todaySteps: 10240, streak: 8, lastActive: '5m ago'),
      const FriendItem(id: 'f-2', name: 'Aman', avatarUrl: null, level: 11, title: '10K Warrior', todaySteps: 9800, streak: 5, lastActive: '12m ago'),
      const FriendItem(id: 'f-3', name: 'Priya', avatarUrl: null, level: 9, title: 'Night Walker', todaySteps: 7650, streak: 4, lastActive: '30m ago'),
      const FriendItem(id: 'f-4', name: 'Vikram', avatarUrl: null, level: 7, title: 'Novice Walker', todaySteps: 5400, streak: 2, lastActive: '1h ago'),
    ];
  }
});

final groupBattleProvider = FutureProvider<GroupBattleData>((ref) async {
  final dio = ref.watch(dioClientProvider);
  try {
    final response = await dio.get('/social/battles/active');
    return GroupBattleData.fromJson(response.data as Map<String, dynamic>);
  } catch (_) {
    return const GroupBattleData(
      id: 'battle-current',
      title: 'Weekly Community Clash',
      status: 'ACTIVE',
      endsInHours: 42,
      teamA: GroupBattleTeam(
        id: 'team-a',
        name: 'The Night Walkers',
        weeklySteps: 245000,
        mvp: 'Rahul (72,450 steps)',
        badge: 'Moon Walker',
      ),
      teamB: GroupBattleTeam(
        id: 'team-b',
        name: 'Fitness Freaks',
        weeklySteps: 218000,
        mvp: 'Arjun (68,100 steps)',
        badge: 'Iron Strider',
      ),
      userTeam: 'team-a',
      stepDifference: 27000,
      rewardXp: 500,
      rewardBadge: 'Weekly Battle Champion Trophy',
    );
  }
});

final userGroupsProvider = FutureProvider<List<CommunityGroupItem>>((ref) async {
  final dio = ref.watch(dioClientProvider);
  try {
    final response = await dio.get('/social/groups');
    final list = response.data as List<dynamic>;
    return list.map((e) => CommunityGroupItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    return [
      const CommunityGroupItem(
        id: 'grp-1',
        name: 'The Night Walkers',
        description: 'Midnight strollers and evening 10K chasers.',
        inviteCode: 'NIGHTWALK',
        isPrivate: true,
        weeklySteps: 245300,
        totalTrophies: 6,
        membersCount: 14,
        isUserMember: true,
      ),
    ];
  }
});

final groupLeaderboardProvider = FutureProvider.family<List<GroupLeaderboardEntry>, String>((ref, groupId) async {
  final dio = ref.watch(dioClientProvider);
  try {
    final response = await dio.get('/social/groups/$groupId/leaderboard');
    final list = response.data as List<dynamic>;
    return list.map((e) => GroupLeaderboardEntry.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    return const [
      GroupLeaderboardEntry(rank: 1, name: 'Rahul', steps: 72450, isYou: false, level: 14),
      GroupLeaderboardEntry(rank: 2, name: 'Aman', steps: 65200, isYou: false, level: 11),
      GroupLeaderboardEntry(rank: 3, name: 'You', steps: 58320, isYou: true, level: 12),
      GroupLeaderboardEntry(rank: 4, name: 'Priya', steps: 48900, isYou: false, level: 9),
      GroupLeaderboardEntry(rank: 5, name: 'Vikram', steps: 36500, isYou: false, level: 7),
    ];
  }
});
