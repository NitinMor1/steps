import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/social_models.dart';
import '../network/dio_client.dart';
import 'auth_provider.dart';

@immutable
class LeaderboardQuery {
  final String scope; // 'global' | 'group' | 'friends'
  final String period; // 'today' | 'week' | 'all'
  final String? groupId;

  const LeaderboardQuery({
    required this.scope,
    required this.period,
    this.groupId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LeaderboardQuery &&
          runtimeType == other.runtimeType &&
          scope == other.scope &&
          period == other.period &&
          groupId == other.groupId;

  @override
  int get hashCode => Object.hash(scope, period, groupId);
}

dynamic _unwrap(dynamic raw) {
  if (raw is Map && raw.containsKey('data')) {
    return raw['data'];
  }
  return raw;
}

final friendsProvider = FutureProvider<List<FriendItem>>((ref) async {
  ref.watch(authProvider.select((a) => a.valueOrNull?.id));
  final dio = ref.watch(dioClientProvider);
  final response = await dio.get('/social/friends');
  final list = _unwrap(response.data) as List<dynamic>;
  return list
      .map((e) => FriendItem.fromJson(e as Map<String, dynamic>))
      .toList();
});

final friendRequestsProvider = FutureProvider<FriendRequestsBundle>((ref) async {
  ref.watch(authProvider.select((a) => a.valueOrNull?.id));
  final dio = ref.watch(dioClientProvider);
  final response = await dio.get('/social/friends/requests');
  return FriendRequestsBundle.fromJson(
      Map<String, dynamic>.from(_unwrap(response.data) as Map));
});

final userSearchProvider =
    FutureProvider.family<List<UserSearchItem>, String>((ref, query) async {
  final dio = ref.watch(dioClientProvider);
  final response = await dio.get(
    '/social/friends/search',
    queryParameters: {'q': query},
  );
  final list = _unwrap(response.data) as List<dynamic>;
  return list
      .map((e) => UserSearchItem.fromJson(e as Map<String, dynamic>))
      .toList();
});

final userGroupsProvider = FutureProvider<List<CommunityGroupItem>>((ref) async {
  ref.watch(authProvider.select((a) => a.valueOrNull?.id));
  final dio = ref.watch(dioClientProvider);
  final response = await dio.get('/social/groups');
  final list = _unwrap(response.data) as List<dynamic>;
  return list
      .map((e) => CommunityGroupItem.fromJson(e as Map<String, dynamic>))
      .toList();
});

final groupMembersProvider =
    FutureProvider.family<List<GroupMemberItem>, String>((ref, groupId) async {
  final dio = ref.watch(dioClientProvider);
  final response = await dio.get('/social/groups/$groupId/members');
  final list = _unwrap(response.data) as List<dynamic>;
  return list
      .map((e) => GroupMemberItem.fromJson(e as Map<String, dynamic>))
      .toList();
});

final leaderboardProvider =
    FutureProvider.family<LeaderboardResponse, LeaderboardQuery>(
        (ref, query) async {
  ref.watch(authProvider.select((a) => a.valueOrNull?.id));
  final dio = ref.watch(dioClientProvider);
  final response = await dio.get(
    '/social/leaderboard',
    queryParameters: {
      'scope': query.scope,
      'period': query.period,
      if (query.groupId != null) 'groupId': query.groupId,
    },
  );
  return LeaderboardResponse.fromJson(
      Map<String, dynamic>.from(_unwrap(response.data) as Map));
});

final activeBattlesProvider =
    FutureProvider.family<ActiveBattlesPayload, String?>((ref, groupId) async {
  ref.watch(authProvider.select((a) => a.valueOrNull?.id));
  final dio = ref.watch(dioClientProvider);
  final response = await dio.get(
    '/social/battles/active',
    queryParameters: {
      if (groupId != null) 'groupId': groupId,
    },
  );
  return ActiveBattlesPayload.fromJson(
      Map<String, dynamic>.from(_unwrap(response.data) as Map));
});

final socialActionsProvider = Provider<SocialActions>((ref) {
  return SocialActions(ref);
});

class SocialActions {
  final Ref _ref;
  SocialActions(this._ref);

  void refreshAll() {
    _ref.invalidate(friendsProvider);
    _ref.invalidate(friendRequestsProvider);
    _ref.invalidate(userGroupsProvider);
    _ref.invalidate(leaderboardProvider);
    _ref.invalidate(activeBattlesProvider);
    _ref.invalidate(groupMembersProvider);
  }

  Future<void> sendFriendRequest(String friendId) async {
    final dio = _ref.read(dioClientProvider);
    await dio.post('/social/friends/request', data: {'friendId': friendId});
    _ref.invalidate(friendRequestsProvider);
    _ref.invalidate(friendsProvider);
    _ref.invalidate(userSearchProvider);
  }

  Future<void> respondFriendRequest(String requestId, String action) async {
    final dio = _ref.read(dioClientProvider);
    await dio.post('/social/friends/respond', data: {
      'requestId': requestId,
      'action': action,
    });
    refreshAll();
  }

  Future<void> removeFriend(String friendId) async {
    final dio = _ref.read(dioClientProvider);
    await dio.delete('/social/friends/$friendId');
    refreshAll();
  }

  Future<void> sendReaction({
    String? activityId,
    required String receiverId,
    String reaction = 'HIGH_FIVE',
  }) async {
    final dio = _ref.read(dioClientProvider);
    await dio.post('/social/react', data: {
      if (activityId != null) 'activityId': activityId,
      'receiverId': receiverId,
      'reaction': reaction,
    });
  }

  Future<void> createGroup({
    required String name,
    String? description,
    bool isPrivate = false,
  }) async {
    final dio = _ref.read(dioClientProvider);
    await dio.post('/social/groups', data: {
      'name': name,
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
      'isPrivate': isPrivate,
    });
    refreshAll();
  }

  Future<void> joinGroup(String inviteCode) async {
    final dio = _ref.read(dioClientProvider);
    await dio.post('/social/groups/join', data: {'inviteCode': inviteCode});
    refreshAll();
  }

  Future<void> addFriendToGroup(String groupId, String friendId) async {
    final dio = _ref.read(dioClientProvider);
    await dio.post('/social/groups/$groupId/add-friend', data: {
      'friendId': friendId,
    });
    refreshAll();
  }

  Future<void> leaveGroup(String groupId) async {
    final dio = _ref.read(dioClientProvider);
    await dio.post('/social/groups/$groupId/leave');
    refreshAll();
  }

  Future<void> startBattle(String myGroupId) async {
    final dio = _ref.read(dioClientProvider);
    await dio.post('/social/battles/challenge', data: {
      'myGroupId': myGroupId,
      'durationDays': 7,
    });
    _ref.invalidate(activeBattlesProvider);
  }
}
