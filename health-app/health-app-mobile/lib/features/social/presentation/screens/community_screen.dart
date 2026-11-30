import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/social_provider.dart';
import '../../../../core/models/social_models.dart';

class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key});

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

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
    final battleAsync = ref.watch(groupBattleProvider);
    final friendsAsync = ref.watch(friendsProvider);
    final groupsAsync = ref.watch(userGroupsProvider);
    final leaderboardAsync = ref.watch(groupLeaderboardProvider('grp-1'));

    return Scaffold(
      backgroundColor: const Color(0xFF070B0E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF070B0E),
        elevation: 0,
        title: const Text(
          'Community & Battles',
          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Invite Friend',
            icon: const Icon(Icons.person_add_alt_1_rounded, color: Color(0xFF00E676)),
            onPressed: () => _showInviteDialog(context),
          ),
          IconButton(
            tooltip: 'Join Group',
            icon: const Icon(Icons.group_add_rounded, color: Colors.white70),
            onPressed: () => _showJoinGroupDialog(context),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF00E676),
          indicatorWeight: 3,
          labelColor: const Color(0xFF00E676),
          unselectedLabelColor: const Color(0xFF7A8B99),
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(text: 'SQUAD BATTLE'),
            Tab(text: 'LEADERBOARD'),
            Tab(text: 'GROUPS & FRIENDS'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSquadBattleTab(battleAsync),
          _buildLeaderboardTab(leaderboardAsync),
          _buildGroupsAndFriendsTab(groupsAsync, friendsAsync),
        ],
      ),
    );
  }

  // ── Tab 1: Squad Battle View ───────────────────────────────────────────────
  Widget _buildSquadBattleTab(AsyncValue<GroupBattleData> battleAsync) {
    final battle = battleAsync.valueOrNull;
    if (battle == null) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)));
    }

    final totalSteps = battle.teamA.weeklySteps + battle.teamB.weeklySteps;
    final ratioA = totalSteps > 0 ? (battle.teamA.weeklySteps / totalSteps) : 0.5;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Battle Banner Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF241432), Color(0xFF101920)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFFF3D71).withOpacity(0.4)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF3D71).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('LIVE CLASH', style: TextStyle(color: Color(0xFFFF3D71), fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                    Text(
                      'Ends in ${battle.endsInHours} hours',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Teams Row
                Row(
                  children: [
                    // Team A
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.shield_rounded, color: Color(0xFF00E676), size: 36),
                          const SizedBox(height: 6),
                          Text(
                            battle.teamA.name,
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${(battle.teamA.weeklySteps / 1000).toStringAsFixed(1)}K steps',
                            style: const TextStyle(color: Color(0xFF00E676), fontSize: 18, fontWeight: FontWeight.w900),
                          ),
                          Text(
                            'MVP: ${battle.teamA.mvp}',
                            style: const TextStyle(color: Colors.white54, fontSize: 10),
                          ),
                        ],
                      ),
                    ),

                    // VS
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF3D71).withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Text('VS', style: TextStyle(color: Color(0xFFFF3D71), fontWeight: FontWeight.w900, fontSize: 14)),
                    ),

                    // Team B
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Icon(Icons.shield_outlined, color: Color(0xFFFF9100), size: 36),
                          const SizedBox(height: 6),
                          Text(
                            battle.teamB.name,
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${(battle.teamB.weeklySteps / 1000).toStringAsFixed(1)}K steps',
                            style: const TextStyle(color: Color(0xFFFF9100), fontSize: 18, fontWeight: FontWeight.w900),
                          ),
                          Text(
                            'MVP: ${battle.teamB.mvp}',
                            style: const TextStyle(color: Colors.white54, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Tug of War Progress Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    height: 12,
                    child: Row(
                      children: [
                        Expanded(flex: (ratioA * 100).toInt(), child: Container(color: const Color(0xFF00E676))),
                        Expanded(flex: ((1 - ratioA) * 100).toInt(), child: Container(color: const Color(0xFFFF9100))),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Your team (${battle.teamA.name}) leads by ${battle.stepDifference.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => "${m[1]},")} steps!',
                  style: const TextStyle(color: Color(0xFF00E676), fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Rewards Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF101920),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Row(
              children: [
                const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD700), size: 36),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Winner Trophy & Spoils', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 3),
                      Text(
                        'Winning group earns ${battle.rewardXp} XP per member + "${battle.rewardBadge}" badge for squad profile.',
                        style: const TextStyle(color: Color(0xFF7A8B99), fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Tab 2: Group Leaderboard View ──────────────────────────────────────────
  Widget _buildLeaderboardTab(AsyncValue<List<GroupLeaderboardEntry>> leaderboardAsync) {
    final list = leaderboardAsync.valueOrNull ?? [];

    return ListView.builder(
      padding: const EdgeInsets.all(18),
      itemCount: list.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF101920),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Row(
              children: [
                const Icon(Icons.flash_on_rounded, color: Color(0xFFFFD700), size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'The Night Walkers — Weekly Board',
                        style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Rahul just crossed 10,000 steps. You are 1,200 steps behind him!',
                        style: TextStyle(color: Color(0xFF00E676), fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        final entry = list[i - 1];
        final isTop3 = entry.rank <= 3;
        final rankColor = entry.rank == 1
            ? const Color(0xFFFFD700)
            : entry.rank == 2
                ? const Color(0xFFC0C0C0)
                : entry.rank == 3
                    ? const Color(0xFFCD7F32)
                    : const Color(0xFF7A8B99);

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: entry.isYou ? const Color(0xFF14241E) : const Color(0xFF101920),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: entry.isYou ? const Color(0xFF00E676).withOpacity(0.4) : Colors.white.withOpacity(0.06),
            ),
          ),
          child: Row(
            children: [
              // Rank
              SizedBox(
                width: 32,
                child: Text(
                  '#${entry.rank}',
                  style: TextStyle(
                    color: rankColor,
                    fontSize: 16,
                    fontWeight: isTop3 ? FontWeight.w900 : FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Avatar
              CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFF1E2E38),
                child: Text(
                  entry.name[0],
                  style: TextStyle(color: entry.isYou ? const Color(0xFF00E676) : Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),

              // Name & Level
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          entry.name,
                          style: TextStyle(
                            color: entry.isYou ? const Color(0xFF00E676) : Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (entry.isYou) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00E676).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text('YOU', style: TextStyle(color: Color(0xFF00E676), fontSize: 9, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ],
                    ),
                    Text('Level ${entry.level} Strider', style: const TextStyle(color: Color(0xFF7A8B99), fontSize: 11)),
                  ],
                ),
              ),

              // Steps
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    entry.steps.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},'),
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const Text('weekly steps', style: TextStyle(color: Color(0xFF7A8B99), fontSize: 10)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Tab 3: Groups & Friends ────────────────────────────────────────────────
  Widget _buildGroupsAndFriendsTab(
    AsyncValue<List<CommunityGroupItem>> groupsAsync,
    AsyncValue<List<FriendItem>> friendsAsync,
  ) {
    final groups = groupsAsync.valueOrNull ?? [];
    final friends = friendsAsync.valueOrNull ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section 1: My Fitness Groups
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('My Fitness Groups', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              TextButton.icon(
                onPressed: () => _showCreateGroupDialog(context),
                icon: const Icon(Icons.add, color: Color(0xFF00E676), size: 16),
                label: const Text('Create Group', style: TextStyle(color: Color(0xFF00E676), fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...groups.map((g) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF101920),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withOpacity(0.06)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E676).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.groups_rounded, color: Color(0xFF00E676), size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(g.name, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 2),
                          Text('${g.membersCount} members • Code: ${g.inviteCode}', style: const TextStyle(color: Color(0xFF7A8B99), fontSize: 12)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, color: Colors.white54, size: 18),
                      tooltip: 'Copy Code',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: g.inviteCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Copied invite code: ${g.inviteCode}')),
                        );
                      },
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 24),

          // Section 2: Friends List
          const Text('Friends & Strides', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ...friends.map((f) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF101920),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.06)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: const Color(0xFF1E2E38),
                      child: Text(f.name[0], style: const TextStyle(color: Color(0xFF00E676), fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(f.name, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                          Text('${f.title} • Streak: ${f.streak}🔥', style: const TextStyle(color: Color(0xFF7A8B99), fontSize: 11)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('${f.todaySteps}', style: const TextStyle(color: Color(0xFF00E676), fontSize: 14, fontWeight: FontWeight.bold)),
                        const Text('steps today', style: TextStyle(color: Colors.white38, fontSize: 10)),
                      ],
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  // ── Dialogs ───────────────────────────────────────────────────────────────
  void _showInviteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF141E24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Invite a Friend', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Share your invite code or link so your friends can compete and walk with you!',
              style: TextStyle(color: Color(0xFF7A8B99), fontSize: 13),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0B1216),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('STRIDE-8824', style: TextStyle(color: Color(0xFF00E676), fontWeight: FontWeight.bold, fontSize: 16)),
                  IconButton(
                    icon: const Icon(Icons.copy, color: Colors.white70, size: 18),
                    onPressed: () {
                      Clipboard.setData(const ClipboardData(text: 'https://stride.app/invite/STRIDE-8824'));
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Invite link copied!')),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showJoinGroupDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF141E24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Join Community Group', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Enter 6-digit invite code',
            hintStyle: TextStyle(color: Colors.white38),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E676)),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Successfully joined community group!')),
              );
            },
            child: const Text('Join', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showCreateGroupDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF141E24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Create Fitness Group', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: nameCtrl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Group Name (e.g. Dawn Striders)',
            hintStyle: TextStyle(color: Colors.white38),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E676)),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Created "${nameCtrl.text.trim()}"!')),
              );
            },
            child: const Text('Create', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
