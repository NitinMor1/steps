import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/social_models.dart';
import '../../../../core/providers/social_provider.dart';

const _bg = Color(0xFF181A20);
const _card = Color(0xFF22242D);
const _green = Color(0xFF00E5A3);
const _purple = Color(0xFF9B6DFF);
const _purpleLight = Color(0xFFB892FF);
const _gold = Color(0xFFFFD700);
const _muted = Color(0xFF9E9EAA);

String _fmtNum(int value) => value.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );

class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key});

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  String? _battleGroupId; // null => Friends Step Race
  String _leaderboardScope = 'global'; // 'global' | 'friends' | 'group'
  String _leaderboardPeriod = 'week'; // 'today' | 'week' | 'all'
  String? _leaderboardGroupId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(userGroupsProvider);
    final groups = groupsAsync.valueOrNull ?? const <CommunityGroupItem>[];
    final effectiveLbGroupId = _leaderboardGroupId ??
        (groups.isNotEmpty ? groups.first.id : null);

    final battleAsync = ref.watch(activeBattlesProvider(_battleGroupId));
    final leaderboardAsync = ref.watch(
      leaderboardProvider(
        LeaderboardQuery(
          scope: _leaderboardScope,
          period: _leaderboardPeriod,
          groupId: _leaderboardScope == 'group' ? effectiveLbGroupId : null,
        ),
      ),
    );
    final friendsAsync = ref.watch(friendsProvider);
    final requestsAsync = ref.watch(friendRequestsProvider);
    final pendingCount = requestsAsync.valueOrNull?.incoming.length ?? 0;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Modern Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Community',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Race friends, climb boards & squad up',
                          style: TextStyle(color: _muted, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Material(
                        color: _card,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _showFindFriendsSheet(context),
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(Icons.person_add_alt_1_rounded,
                                color: _purpleLight, size: 20),
                          ),
                        ),
                      ),
                      if (pendingCount > 0)
                        Positioned(
                          right: -2,
                          top: -2,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Color(0xFFFF6B6B),
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '$pendingCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: _card,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _showGroupActionsDialog(context),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.group_add_rounded,
                            color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Segmented Pill Tab Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
              child: Container(
                height: 44,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.055)),
                ),
                child: TabBar(
                  controller: _tabController,
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: _purple,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: _muted,
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  tabs: const [
                    Tab(text: 'Step Games'),
                    Tab(text: 'Leaderboard'),
                    Tab(text: 'Squads'),
                  ],
                ),
              ),
            ),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildBattlesTab(battleAsync, groups),
                  _buildLeaderboardTab(
                      leaderboardAsync, groups, effectiveLbGroupId),
                  _buildGroupsAndFriendsTab(
                      groupsAsync, friendsAsync, requestsAsync),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Tab 1: Step Games & Squad Battles ──────────────────────────────────────
  Widget _buildBattlesTab(
    AsyncValue<ActiveBattlesPayload> battleAsync,
    List<CommunityGroupItem> groups,
  ) {
    return RefreshIndicator(
      color: _green,
      onRefresh: () async => ref.read(socialActionsProvider).refreshAll(),
      child: battleAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: _green)),
        error: (err, _) => _ErrorCard(
          message: 'Could not load step games: $err',
          onRetry: () => ref.invalidate(activeBattlesProvider(_battleGroupId)),
        ),
        data: (payload) {
          final standings = payload.raceStandings;
          final leader = standings.isNotEmpty ? standings.first : null;

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 120),
            children: [
              // Race Scope Selector (Friends vs any Group)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'Friends Race',
                      selected: _battleGroupId == null,
                      onTap: () => setState(() => _battleGroupId = null),
                    ),
                    ...groups.map(
                      (g) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _FilterChip(
                          label: g.name,
                          selected: _battleGroupId == g.id,
                          onTap: () => setState(() => _battleGroupId = g.id),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Max Steps Game Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF231D38), Color(0xFF1B1E28)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _purple.withOpacity(0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _green.withOpacity(0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'TODAY MAX STEPS GAME',
                            style: TextStyle(
                              color: _green,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        if (leader != null)
                          Row(
                            children: [
                              const Icon(Icons.workspace_premium_rounded,
                                  color: _gold, size: 18),
                              const SizedBox(width: 4),
                              Text(
                                '${leader.name} leads',
                                style: const TextStyle(
                                  color: _gold,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      payload.raceTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'See who hits the highest steps today. Every step updates live!',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    if (standings.length <= 1)
                      _EmptyInlineHint(
                        text:
                            'Add friends or join a group to race head-to-head!',
                        actionLabel: 'Find Friends',
                        onAction: () => _showFindFriendsSheet(context),
                      )
                    else
                      ...standings.map((p) => _RaceParticipantRow(
                            participant: p,
                            onCheer: p.isYou
                                ? null
                                : () => _cheerUser(p.userId, p.name),
                          )),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Squad vs Squad Battle Section
              if (payload.groupBattle != null)
                _buildSquadBattleCard(payload.groupBattle!)
              else if (groups.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.06)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.sports_mma_rounded,
                              color: Color(0xFFFF6B6B), size: 22),
                          SizedBox(width: 8),
                          Text(
                            'Squad Clash Battle',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Challenge another group with "${groups.first.name}" for a 7-day step battle and earn 500 XP + Trophy!',
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _purple,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () async {
                            try {
                              await ref
                                  .read(socialActionsProvider)
                                  .startBattle(groups.first.id);
                              if (mounted) {
                                _showSnack('7-Day Squad Battle started!');
                              }
                            } catch (e) {
                              if (mounted) {
                                _showSnack('Could not start battle: $e');
                              }
                            }
                          },
                          icon: const Icon(Icons.flash_on_rounded),
                          label: const Text('Start 7-Day Group Battle'),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.06)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Create a Friend Group',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Make a squad with your friends to track group progress and battle other squads.',
                        style: TextStyle(color: _muted, fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _green,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => _showGroupActionsDialog(context),
                        icon: const Icon(Icons.group_add_rounded),
                        label: const Text('Create or Join Group'),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSquadBattleCard(GroupBattleData battle) {
    final totalSteps = battle.teamA.weeklySteps + battle.teamB.weeklySteps;
    final ratioA = totalSteps > 0 ? (battle.teamA.weeklySteps / totalSteps) : 0.5;
    final flexA = (ratioA * 100).round().clamp(5, 95);
    final flexB = 100 - flexA;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF241432), Color(0xFF171B26)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFFF3D71).withOpacity(0.4)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF3D71).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'SQUAD CLASH',
                  style: TextStyle(
                    color: Color(0xFFFF3D71),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                'Ends in ${battle.endsInHours}h',
                style: const TextStyle(color: _muted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      battle.teamA.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_fmtNum(battle.teamA.weeklySteps)} steps',
                      style: const TextStyle(
                        color: _green,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'MVP: ${battle.teamA.mvp}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'VS',
                  style: TextStyle(
                    color: _gold,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      battle.teamB.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_fmtNum(battle.teamB.weeklySteps)} steps',
                      style: const TextStyle(
                        color: Color(0xFFFF9100),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'MVP: ${battle.teamB.mvp}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  Expanded(flex: flexA, child: Container(color: _purple)),
                  Expanded(
                      flex: flexB,
                      child: Container(color: const Color(0xFFFF9A67))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Lead margin: ${_fmtNum(battle.stepDifference)} steps • Reward: ${battle.rewardXp} XP',
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  // ── Tab 2: Dynamic Leaderboard (Global / Friends / Group) ──────────────────
  Widget _buildLeaderboardTab(
    AsyncValue<LeaderboardResponse> leaderboardAsync,
    List<CommunityGroupItem> groups,
    String? effectiveGroupId,
  ) {
    return RefreshIndicator(
      color: _green,
      onRefresh: () async => ref.read(socialActionsProvider).refreshAll(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 120),
        children: [
          // Scope Selector: Global vs Friends vs Group
          Row(
            children: [
              Expanded(
                child: _ScopePill(
                  label: 'Global',
                  icon: Icons.public_rounded,
                  selected: _leaderboardScope == 'global',
                  onTap: () => setState(() => _leaderboardScope = 'global'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ScopePill(
                  label: 'Friends',
                  icon: Icons.people_rounded,
                  selected: _leaderboardScope == 'friends',
                  onTap: () => setState(() => _leaderboardScope = 'friends'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ScopePill(
                  label: 'Group',
                  icon: Icons.groups_rounded,
                  selected: _leaderboardScope == 'group',
                  onTap: () => setState(() => _leaderboardScope = 'group'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Time Period Filter: Today / This Week / All Time
          Row(
            children: [
              _FilterChip(
                label: 'Today',
                selected: _leaderboardPeriod == 'today',
                onTap: () => setState(() => _leaderboardPeriod = 'today'),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'This Week',
                selected: _leaderboardPeriod == 'week',
                onTap: () => setState(() => _leaderboardPeriod = 'week'),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'All Time',
                selected: _leaderboardPeriod == 'all',
                onTap: () => setState(() => _leaderboardPeriod = 'all'),
              ),
            ],
          ),

          // Group Picker when Scope == 'group'
          if (_leaderboardScope == 'group' && groups.isNotEmpty) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: groups
                    .map(
                      (g) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _FilterChip(
                          label: g.name,
                          selected: effectiveGroupId == g.id,
                          onTap: () =>
                              setState(() => _leaderboardGroupId = g.id),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],

          const SizedBox(height: 14),

          leaderboardAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.only(top: 48),
              child: Center(child: CircularProgressIndicator(color: _green)),
            ),
            error: (err, _) => _ErrorCard(
              message: 'Could not load leaderboard: $err',
              onRetry: () => ref.invalidate(leaderboardProvider),
            ),
            data: (data) {
              if (_leaderboardScope == 'group' && groups.isEmpty) {
                return _EmptyInlineHint(
                  text:
                      'You are not in any group yet. Create or join a group to see its leaderboard!',
                  actionLabel: 'Create / Join Group',
                  onAction: () => _showGroupActionsDialog(context),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Summary Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(18),
                      border:
                          Border.all(color: Colors.white.withOpacity(0.06)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.flash_on_rounded,
                            color: _gold, size: 26),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _leaderboardScope == 'global'
                                    ? 'Universal App Leaderboard (${data.totalParticipants} walkers)'
                                    : _leaderboardScope == 'friends'
                                        ? 'Friends Leaderboard (${data.totalParticipants})'
                                        : '${data.groupName ?? 'Group'} Board',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                data.leaderGapText,
                                style: const TextStyle(
                                    color: _green, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (data.entries.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No step activity recorded yet for this period.',
                          style: TextStyle(color: _muted),
                        ),
                      ),
                    )
                  else if (data.entries.length >= 3) ...[
                    _LeaderboardPodium(topThree: data.entries.take(3).toList()),
                    const SizedBox(height: 14),
                    ...data.entries
                        .skip(3)
                        .map((entry) => _LeaderboardRow(entry: entry)),
                  ] else
                    ...data.entries.map((entry) => _LeaderboardRow(entry: entry)),

                  if (data.myEntry != null &&
                      !data.entries.any((e) => e.isYou)) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Center(
                        child: Text('•••', style: TextStyle(color: _muted)),
                      ),
                    ),
                    _LeaderboardRow(entry: data.myEntry!),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Tab 3: Groups & Friends ────────────────────────────────────────────────
  Widget _buildGroupsAndFriendsTab(
    AsyncValue<List<CommunityGroupItem>> groupsAsync,
    AsyncValue<List<FriendItem>> friendsAsync,
    AsyncValue<FriendRequestsBundle> requestsAsync,
  ) {
    final groups = groupsAsync.valueOrNull ?? const <CommunityGroupItem>[];
    final friends = friendsAsync.valueOrNull ?? const <FriendItem>[];
    final requests = requestsAsync.valueOrNull;

    return RefreshIndicator(
      color: _green,
      onRefresh: () async => ref.read(socialActionsProvider).refreshAll(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 120),
        children: [
          // Quick Actions Row
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _purple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => _showFindFriendsSheet(context),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: const Text('Add Friend',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withOpacity(0.14)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => _showGroupActionsDialog(context),
                  icon: const Icon(Icons.group_add_rounded,
                      size: 18, color: _purpleLight),
                  label: const Text('Squads',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Incoming Friend Requests
          if (requests != null && requests.incoming.isNotEmpty) ...[
            const Text(
              'FRIEND REQUESTS',
              style: TextStyle(
                color: _gold,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 10),
            ...requests.incoming.map(
              (r) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _gold.withOpacity(0.35)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: _purple.withOpacity(0.25),
                      child: Text(
                        r.name.isNotEmpty ? r.name[0].toUpperCase() : 'W',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.name,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold)),
                          Text('Lv ${r.level} • ${r.title}',
                              style:
                                  const TextStyle(color: _muted, fontSize: 11)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: _muted),
                      onPressed: () => ref
                          .read(socialActionsProvider)
                          .respondFriendRequest(r.requestId, 'DECLINE'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _green,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: () => ref
                          .read(socialActionsProvider)
                          .respondFriendRequest(r.requestId, 'ACCEPT'),
                      child: const Text('Accept'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // My Groups Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'MY FRIEND GROUPS',
                style: TextStyle(
                  color: _muted,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              TextButton.icon(
                onPressed: () => _showGroupActionsDialog(context),
                icon: const Icon(Icons.add_circle_outline_rounded,
                    size: 16, color: _green),
                label: const Text('New / Join',
                    style: TextStyle(color: _green, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (groupsAsync.isLoading)
            const Center(child: CircularProgressIndicator(color: _green))
          else if (groups.isEmpty)
            _EmptyInlineHint(
              text:
                  'No groups yet. Create a group and share the invite code with friends!',
              actionLabel: 'Create or Join Group',
              onAction: () => _showGroupActionsDialog(context),
            )
          else
            ...groups.map(
              (g) => _GroupCard(
                group: g,
                onCopyCode: () {
                  Clipboard.setData(ClipboardData(text: g.inviteCode));
                  _showSnack('Invite code "${g.inviteCode}" copied!');
                },
                onViewMembers: () => _showGroupMembersSheet(context, g),
                onAddFriend: () => _showAddFriendToGroupSheet(context, g, friends),
                onLeave: () async {
                  await ref.read(socialActionsProvider).leaveGroup(g.id);
                  if (mounted) _showSnack('Left ${g.name}');
                },
              ),
            ),

          const SizedBox(height: 22),

          // Friends Live Progress Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'FRIENDS LIVE PROGRESS',
                style: TextStyle(
                  color: _muted,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              TextButton.icon(
                onPressed: () => _showFindFriendsSheet(context),
                icon: const Icon(Icons.search_rounded, size: 16, color: _green),
                label: const Text('Find Friends',
                    style: TextStyle(color: _green, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (friendsAsync.isLoading)
            const Center(child: CircularProgressIndicator(color: _green))
          else if (friends.isEmpty)
            _EmptyInlineHint(
              text:
                  'Add friends to see their live daily steps, goal progress, and cheer them on!',
              actionLabel: 'Find Friends',
              onAction: () => _showFindFriendsSheet(context),
            )
          else
            ...friends.map(
              (f) => _FriendProgressCard(
                friend: f,
                onCheer: () => _cheerUser(
                  f.id,
                  f.name,
                  activityId: f.todayActivityId,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _cheerUser(
    String receiverId,
    String name, {
    String? activityId,
  }) async {
    try {
      await ref.read(socialActionsProvider).sendReaction(
            activityId: activityId,
            receiverId: receiverId,
          );
      if (mounted) _showSnack('Sent a high-five to $name!');
    } catch (_) {
      if (mounted) _showSnack('High-five sent to $name!');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _card,
      ),
    );
  }

  // ── Modals & Bottom Sheets ─────────────────────────────────────────────────
  void _showFindFriendsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _FindFriendsSheet(),
    );
  }

  void _showGroupMembersSheet(BuildContext context, CommunityGroupItem group) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _GroupMembersSheet(group: group),
    );
  }

  void _showAddFriendToGroupSheet(
    BuildContext context,
    CommunityGroupItem group,
    List<FriendItem> friends,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Add Friend to ${group.name}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (friends.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'You have no friends added yet. Use Find Friends first or share the invite code.',
                  style: TextStyle(color: _muted, fontSize: 13),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: friends.length,
                  itemBuilder: (_, idx) {
                    final f = friends[idx];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: _purple.withOpacity(0.25),
                        child: Text(f.name[0].toUpperCase(),
                            style: const TextStyle(color: Colors.white)),
                      ),
                      title: Text(f.name,
                          style: const TextStyle(color: Colors.white)),
                      subtitle: Text('${_fmtNum(f.todaySteps)} steps today',
                          style: const TextStyle(color: _muted, fontSize: 12)),
                      trailing: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: _green,
                          foregroundColor: Colors.black,
                        ),
                        onPressed: () async {
                          await ref
                              .read(socialActionsProvider)
                              .addFriendToGroup(group.id, f.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            _showSnack('Added ${f.name} to ${group.name}');
                          }
                        },
                        child: const Text('Add'),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showGroupActionsDialog(BuildContext context) {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool isPrivate = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: _card,
          title: const Text('Groups',
              style: TextStyle(color: Colors.white, fontSize: 18)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Join with invite code',
                    style: TextStyle(
                        color: _green,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: codeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          hintText: 'e.g. STEP4821',
                          hintStyle: TextStyle(color: _muted),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: _green,
                          foregroundColor: Colors.black),
                      onPressed: () async {
                        if (codeCtrl.text.trim().isEmpty) return;
                        try {
                          await ref
                              .read(socialActionsProvider)
                              .joinGroup(codeCtrl.text.trim());
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) _showSnack('Joined group!');
                        } catch (e) {
                          if (mounted) _showSnack('Invalid invite code');
                        }
                      },
                      child: const Text('Join'),
                    ),
                  ],
                ),
                const Divider(color: Colors.white12, height: 28),
                const Text('Or create a new group',
                    style: TextStyle(
                        color: _purple,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Group name (e.g. Morning Walkers)',
                    hintStyle: TextStyle(color: _muted),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Description (optional)',
                    hintStyle: TextStyle(color: _muted),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Private (invite code only)',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                  value: isPrivate,
                  activeColor: _purple,
                  onChanged: (v) => setDialogState(() => isPrivate = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: _muted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _purple),
              onPressed: () async {
                if (nameCtrl.text.trim().length < 2) return;
                await ref.read(socialActionsProvider).createGroup(
                      name: nameCtrl.text.trim(),
                      description: descCtrl.text.trim(),
                      isPrivate: isPrivate,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) _showSnack('Group created! Share the code with friends.');
              },
              child: const Text('Create Group'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Helper Widgets ───────────────────────────────────────────────────────────

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _purple.withOpacity(0.22) : _card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? _purple : Colors.white.withOpacity(0.08),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _ScopePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ScopePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? _purple.withOpacity(0.22) : _card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? _purple : Colors.white.withOpacity(0.08),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: selected ? _purple : _muted),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : _muted,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RaceParticipantRow extends StatelessWidget {
  final StepRaceParticipant participant;
  final VoidCallback? onCheer;

  const _RaceParticipantRow({required this.participant, this.onCheer});

  @override
  Widget build(BuildContext context) {
    final p = participant;
    final pct = (p.progress * 100).round();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: p.isYou ? _purple.withOpacity(0.14) : const Color(0xFF1A1C24),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: p.isYou
              ? _purple.withOpacity(0.5)
              : Colors.white.withOpacity(0.06),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.rank == 1
                      ? _gold.withOpacity(0.16)
                      : Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '#${p.rank}',
                  style: TextStyle(
                    color: p.rank == 1 ? _gold : _muted,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              CircleAvatar(
                radius: 15,
                backgroundColor: p.isYou
                    ? _purple.withOpacity(0.28)
                    : Colors.white.withOpacity(0.08),
                child: Text(
                  p.name.isNotEmpty ? p.name[0].toUpperCase() : 'W',
                  style: TextStyle(
                    color: p.isYou ? _purpleLight : Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.isYou ? '${p.name} (You)' : p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.isYou ? _purpleLight : Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      '${_fmtNum(p.todaySteps)} steps · $pct% of goal',
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (onCheer != null) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: onCheer,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _gold.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.back_hand_rounded,
                            color: _gold, size: 14),
                        SizedBox(width: 4),
                        Text(
                          'Cheer',
                          style: TextStyle(
                            color: _gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: p.ratioOfLeader.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: Colors.white.withOpacity(0.08),
              valueColor: AlwaysStoppedAnimation<Color>(
                p.rank == 1 ? _gold : (p.isYou ? _green : _purple),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardPodium extends StatelessWidget {
  final List<GroupLeaderboardEntry> topThree;
  const _LeaderboardPodium({required this.topThree});

  @override
  Widget build(BuildContext context) {
    final first = topThree[0];
    final second = topThree[1];
    final third = topThree[2];

    Widget buildSpot(GroupLeaderboardEntry e, int rank, double height,
        Color accent, bool isWinner) {
      return Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (isWinner)
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Icon(Icons.workspace_premium_rounded,
                    color: _gold, size: 22),
              ),
            CircleAvatar(
              radius: isWinner ? 24 : 20,
              backgroundColor: accent.withOpacity(0.22),
              child: Text(
                e.name.isNotEmpty ? e.name[0].toUpperCase() : 'W',
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w800,
                  fontSize: isWinner ? 17 : 14,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              e.isYou ? 'You' : e.name.split(' ').first,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: e.isYou ? _green : Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              _fmtNum(e.steps),
              style: TextStyle(
                color: accent,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: height,
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [accent.withOpacity(0.26), accent.withOpacity(0.08)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(14)),
                border: Border.all(color: accent.withOpacity(0.35)),
              ),
              alignment: Alignment.center,
              child: Text(
                '#$rank',
                style: TextStyle(
                  color: accent,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          buildSpot(second, 2, 54, const Color(0xFFC0C0C0), false),
          buildSpot(first, 1, 74, _gold, true),
          buildSpot(third, 3, 44, const Color(0xFFCD7F32), false),
        ],
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  final GroupLeaderboardEntry entry;
  const _LeaderboardRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final rankColor = entry.rank == 1
        ? _gold
        : entry.rank == 2
            ? const Color(0xFFC0C0C0)
            : entry.rank == 3
                ? const Color(0xFFCD7F32)
                : _muted;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: entry.isYou ? _green.withOpacity(0.1) : _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: entry.isYou
              ? _green.withOpacity(0.45)
              : Colors.white.withOpacity(0.05),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '#${entry.rank}',
              style: TextStyle(
                color: rankColor,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
          CircleAvatar(
            radius: 18,
            backgroundColor: entry.isYou
                ? _green.withOpacity(0.25)
                : _purple.withOpacity(0.25),
            child: Text(
              entry.name.isNotEmpty ? entry.name[0].toUpperCase() : 'W',
              style: TextStyle(
                color: entry.isYou ? _green : Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.isYou ? '${entry.name} (You)' : entry.name,
                  style: TextStyle(
                    color: entry.isYou ? _green : Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Lv ${entry.level} • ${entry.title} • 🔥${entry.streak}d',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          Text(
            _fmtNum(entry.steps),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final CommunityGroupItem group;
  final VoidCallback onCopyCode;
  final VoidCallback onViewMembers;
  final VoidCallback onAddFriend;
  final VoidCallback onLeave;

  const _GroupCard({
    required this.group,
    required this.onCopyCode,
    required this.onViewMembers,
    required this.onAddFriend,
    required this.onLeave,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    if (group.description != null &&
                        group.description!.isNotEmpty)
                      Text(
                        group.description!,
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                  ],
                ),
              ),
              InkWell(
                onTap: onCopyCode,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _green.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Text(
                        group.inviteCode,
                        style: const TextStyle(
                          color: _green,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.copy_rounded, color: _green, size: 13),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _StatPill(label: 'Members', value: '${group.membersCount}'),
              const SizedBox(width: 8),
              _StatPill(label: 'Today', value: _fmtNum(group.todaySteps)),
              const SizedBox(width: 8),
              _StatPill(label: 'Week', value: _fmtNum(group.weeklySteps)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Weekly Leader: ${group.leaderName} (${_fmtNum(group.leaderSteps)} steps)',
            style: const TextStyle(color: _gold, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white24),
                  ),
                  onPressed: onViewMembers,
                  icon: const Icon(Icons.bar_chart_rounded, size: 16),
                  label: const Text('Progress', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _green,
                    side: BorderSide(color: _green.withOpacity(0.5)),
                  ),
                  onPressed: onAddFriend,
                  icon: const Icon(Icons.person_add_rounded, size: 16),
                  label:
                      const Text('Add Friend', style: TextStyle(fontSize: 12)),
                ),
              ),
              IconButton(
                tooltip: 'Leave group',
                icon: const Icon(Icons.logout_rounded,
                    color: Color(0xFFFF7777), size: 19),
                onPressed: onLeave,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  const _StatPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: _muted, fontSize: 10)),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FriendProgressCard extends StatelessWidget {
  final FriendItem friend;
  final VoidCallback onCheer;
  const _FriendProgressCard({required this.friend, required this.onCheer});

  @override
  Widget build(BuildContext context) {
    final pct = (friend.progress * 100).round();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: _purple.withOpacity(0.25),
                child: Text(
                  friend.name.isNotEmpty ? friend.name[0].toUpperCase() : 'W',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      friend.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      'Lv ${friend.level} • ${friend.title} • ${friend.lastActive}',
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'High-five',
                icon: const Icon(Icons.back_hand_rounded, color: _gold),
                onPressed: onCheer,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Today: ${_fmtNum(friend.todaySteps)} / ${_fmtNum(friend.dailyGoal)} ($pct%)',
                style: const TextStyle(color: _green, fontSize: 12),
              ),
              Text(
                'Week: ${_fmtNum(friend.weeklySteps)}',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: friend.progress.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: Colors.white10,
              valueColor: const AlwaysStoppedAnimation<Color>(_green),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyInlineHint extends StatelessWidget {
  final String text;
  final String actionLabel;
  final VoidCallback onAction;
  const _EmptyInlineHint({
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: const TextStyle(color: _muted, fontSize: 13)),
          const SizedBox(height: 10),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: Colors.black,
            ),
            onPressed: onAction,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted)),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _FindFriendsSheet extends ConsumerStatefulWidget {
  const _FindFriendsSheet();

  @override
  ConsumerState<_FindFriendsSheet> createState() => _FindFriendsSheetState();
}

class _FindFriendsSheetState extends ConsumerState<_FindFriendsSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final resultsAsync = ref.watch(userSearchProvider(_query));

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      builder: (_, scrollCtrl) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Find & Add Friends',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search by name or email...',
                hintStyle: const TextStyle(color: _muted),
                prefixIcon: const Icon(Icons.search_rounded, color: _muted),
                filled: true,
                fillColor: _card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: resultsAsync.when(
                loading: () => const Center(
                    child: CircularProgressIndicator(color: _green)),
                error: (e, _) => Center(
                    child: Text('Search failed: $e',
                        style: const TextStyle(color: _muted))),
                data: (users) {
                  if (users.isEmpty) {
                    return const Center(
                      child: Text('No users found.',
                          style: TextStyle(color: _muted)),
                    );
                  }
                  return ListView.builder(
                    controller: scrollCtrl,
                    itemCount: users.length,
                    itemBuilder: (_, idx) {
                      final u = users[idx];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: _purple.withOpacity(0.25),
                          child: Text(u.name[0].toUpperCase(),
                              style: const TextStyle(color: Colors.white)),
                        ),
                        title: Text(u.name,
                            style: const TextStyle(color: Colors.white)),
                        subtitle: Text(
                          'Lv ${u.level} • ${_fmtNum(u.todaySteps)} steps today',
                          style: const TextStyle(color: _muted, fontSize: 12),
                        ),
                        trailing: switch (u.friendshipStatus) {
                          'ACCEPTED' => const Chip(
                              label: Text('Friends',
                                  style: TextStyle(
                                      color: _green, fontSize: 11)),
                              backgroundColor: _card,
                            ),
                          'PENDING_SENT' => const Chip(
                              label: Text('Requested',
                                  style: TextStyle(
                                      color: _muted, fontSize: 11)),
                              backgroundColor: _card,
                            ),
                          'PENDING_RECEIVED' => FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: _green,
                                foregroundColor: Colors.black,
                              ),
                              onPressed: u.requestId == null
                                  ? null
                                  : () => ref
                                      .read(socialActionsProvider)
                                      .respondFriendRequest(
                                          u.requestId!, 'ACCEPT'),
                              child: const Text('Accept'),
                            ),
                          _ => FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: _purple,
                              ),
                              onPressed: () => ref
                                  .read(socialActionsProvider)
                                  .sendFriendRequest(u.id),
                              child: const Text('Add'),
                            ),
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupMembersSheet extends ConsumerWidget {
  final CommunityGroupItem group;
  const _GroupMembersSheet({required this.group});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(groupMembersProvider(group.id));

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      maxChildSize: 0.9,
      builder: (_, scrollCtrl) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${group.name} — Live Progress',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: membersAsync.when(
                loading: () => const Center(
                    child: CircularProgressIndicator(color: _green)),
                error: (e, _) => Center(
                    child: Text('Could not load members: $e',
                        style: const TextStyle(color: _muted))),
                data: (members) => ListView.builder(
                  controller: scrollCtrl,
                  itemCount: members.length,
                  itemBuilder: (_, idx) {
                    final m = members[idx];
                    final pct = (m.progress * 100).round();
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: m.isYou
                              ? _green.withOpacity(0.45)
                              : Colors.white10,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                m.isYou ? '${m.name} (You)' : m.name,
                                style: TextStyle(
                                  color: m.isYou ? _green : Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Today: ${_fmtNum(m.todaySteps)} ($pct%)',
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: m.progress.clamp(0.0, 1.0),
                              minHeight: 6,
                              backgroundColor: Colors.white10,
                              valueColor:
                                  const AlwaysStoppedAnimation<Color>(_green),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Weekly: ${_fmtNum(m.weeklySteps)} steps • Lv ${m.level}',
                            style: const TextStyle(color: _muted, fontSize: 11),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
