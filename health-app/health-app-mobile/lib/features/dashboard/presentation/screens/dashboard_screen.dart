import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/step_tracker_service.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/social_provider.dart';
import '../../../../core/providers/gamification_provider.dart';
import '../../../../core/providers/notifications_provider.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Local state for claimed quests in this session
  final Set<String> _claimedQuestIds = {};

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.97, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _getTimeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final stepState = ref.watch(stepTrackerProvider);
    final user = ref.watch(authProvider).valueOrNull;
    final gamificationAsync = ref.watch(gamificationStatsProvider);
    final questsAsync = ref.watch(dailyQuestsProvider);
    final friendsAsync = ref.watch(friendsProvider);
    final battleAsync = ref.watch(groupBattleProvider);
    final notificationsAsync = ref.watch(smartFeedProvider);

    // Live real-time step tracking data (linked directly with persistent notification & hardware sensor)
    final displaySteps = stepState.todaySteps;
    final displayGoal = stepState.stepGoal > 0 ? stepState.stepGoal : 10000;
    final displayCalories = stepState.activeCalories.toInt();
    final displayDistance = stepState.distanceKm;
    final displayActiveMins = stepState.activeMinutes;
    final double progressPercent = stepState.progressPercent;

    return Scaffold(
      backgroundColor: const Color(0xFF070B0E),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: const Color(0xFF00E676),
          backgroundColor: const Color(0xFF141E24),
          onRefresh: () async {
            ref.invalidate(gamificationStatsProvider);
            ref.invalidate(dailyQuestsProvider);
            ref.invalidate(friendsProvider);
            ref.invalidate(groupBattleProvider);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(left: 18, right: 18, top: 14, bottom: 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── 1. Top Gamified Header ───────────────────────────────
                _buildTopBar(context, user, gamificationAsync, notificationsAsync),
                const SizedBox(height: 16),

                // ── 2. Time-Aware Morning/Daily Health Briefing ───────────
                _buildDynamicBriefing(displaySteps, displayCalories, displayGoal),
                const SizedBox(height: 20),

                // ── 3. Hero Live Step Tracker Ring & Metric Tri-Pod ──────
                _buildHeroStepCard(displaySteps, displayGoal, progressPercent, displayCalories, displayDistance, displayActiveMins),
                const SizedBox(height: 20),

                // ── 4. 7-Day Consistency & Streak Strip ───────────────────
                _buildWeeklyStreakStrip(displaySteps, displayGoal),
                const SizedBox(height: 22),

                // ── 5. Friends Activity Live Ticker with One-Tap Cheers ───
                _buildFriendsTicker(context, friendsAsync),
                const SizedBox(height: 22),

                // ── 6. Daily Habit Quests with Interactive Claim Button ───
                _buildDailyQuests(context, questsAsync),
                const SizedBox(height: 22),

                // ── 7. Live Squad Clash (Team vs Team) ────────────────────
                _buildBattleSnippet(context, battleAsync),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── 1. Top Gamified Header Widget ──────────────────────────────────────────
  Widget _buildTopBar(
    BuildContext context,
    dynamic user,
    AsyncValue<dynamic> gamificationAsync,
    AsyncValue<dynamic> notificationsAsync,
  ) {
    final gameData = gamificationAsync.valueOrNull;
    final level = gameData?.level ?? 12;
    final coins = gameData?.coins ?? 480;
    final streak = gameData?.currentStreak ?? 7;
    final xpProgress = gameData?.xpProgress ?? 0.69;

    return Row(
      children: [
        // Avatar with level ring
        GestureDetector(
          onTap: () => context.go('/profile'),
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 50,
                height: 50,
                child: CircularProgressIndicator(
                  value: xpProgress,
                  strokeWidth: 3.0,
                  backgroundColor: Colors.white.withOpacity(0.08),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF00E676)),
                ),
              ),
              CircleAvatar(
                radius: 21,
                backgroundColor: const Color(0xFF1E2E38),
                child: const Icon(Icons.person, color: Color(0xFF00E676), size: 24),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFAB00),
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 4),
                    ],
                  ),
                  child: Text(
                    'L$level',
                    style: const TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),

        // Greeting & Title
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      '${_getTimeGreeting()}, ${user?.name ?? "Explorer"}',
                      style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF5252).withOpacity(0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🔥', style: TextStyle(fontSize: 11)),
                        const SizedBox(width: 2),
                        Text('$streak', style: const TextStyle(color: Color(0xFFFF5252), fontSize: 11, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                gameData?.title ?? '10K Warrior • Squad MVP',
                style: const TextStyle(color: Color(0xFF7C8BA1), fontSize: 12),
              ),
            ],
          ),
        ),

        // Coin Wallet Pill (Tap to view shop dialog)
        GestureDetector(
          onTap: () => _showCoinShopDialog(context, coins),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF16232B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFFD700).withOpacity(0.35)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.monetization_on, color: Color(0xFFFFD700), size: 16),
                const SizedBox(width: 5),
                Text(
                  '$coins',
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),

        // Notification Bell
        IconButton(
          onPressed: () => _showNotificationSheet(context, notificationsAsync),
          icon: Stack(
            children: [
              const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 24),
              Positioned(
                right: 2,
                top: 2,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(color: Color(0xFFFF3D71), shape: BoxShape.circle),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── 2. Time-Aware Health Briefing Card ─────────────────────────────────────
  Widget _buildDynamicBriefing(int steps, int cal, int goal) {
    final hour = DateTime.now().hour;
    String briefingTitle = 'Morning Briefing • 8:00 AM';
    IconData icon = Icons.wb_sunny_rounded;
    Color iconColor = const Color(0xFFFFAB00);

    if (hour >= 12 && hour < 18) {
      briefingTitle = 'Mid-Day Movement Boost • 2:30 PM';
      icon = Icons.directions_run_rounded;
      iconColor = const Color(0xFF00E676);
    } else if (hour >= 18) {
      briefingTitle = 'Evening Wrap-Up • 8:30 PM';
      icon = Icons.bedtime_rounded;
      iconColor = const Color(0xFF00B0FF);
    }

    final remaining = (goal - steps).clamp(0, goal);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF00E676).withOpacity(0.12),
            const Color(0xFF00B0FF).withOpacity(0.06),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF00E676).withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  briefingTitle,
                  style: const TextStyle(color: Color(0xFF00E676), fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  steps > 0
                      ? 'You have walked ${steps.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (m) => "${m[1]},")} steps ($cal kcal) today. Only $remaining steps away from your ${goal.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (m) => "${m[1]},")} goal!'
                      : 'Today\'s target is ${goal.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (m) => "${m[1]},")} steps. Lace up your shoes and make every stride count!',
                  style: const TextStyle(color: Color(0xFFD4E0ED), fontSize: 13, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 3. Hero Live Step Tracker Ring & Metric Tri-Pod ────────────────────────
  Widget _buildHeroStepCard(
    int steps,
    int goal,
    double progress,
    int calories,
    double distance,
    int activeMins,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF101920),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00E676).withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Step Counter Animated Ring
          ScaleTransition(
            scale: _pulseAnimation,
            child: SizedBox(
              width: 196,
              height: 196,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 180,
                    height: 180,
                    child: CircularProgressIndicator(
                      value: (progress / 100).clamp(0.0, 1.0),
                      strokeWidth: 13,
                      strokeCap: StrokeCap.round,
                      backgroundColor: const Color(0xFF1E2B34),
                      valueColor: const AlwaysStoppedAnimation(Color(0xFF00E676)),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.directions_walk_rounded, color: Color(0xFF00E676), size: 28),
                      const SizedBox(height: 4),
                      Text(
                        steps.toString().replaceAllMapped(
                              RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                              (Match m) => '${m[1]},',
                            ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Goal: ${goal.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (m) => "${m[1]},")}',
                            style: const TextStyle(color: Color(0xFF7A8B99), fontSize: 13),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () => _showEditGoalBottomSheet(context, goal),
                            child: const Icon(Icons.edit_rounded, color: Color(0xFF00E676), size: 14),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00E676).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${progress.toInt()}% achieved',
                          style: const TextStyle(color: Color(0xFF00E676), fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),

          // Sub-metrics Row (Calories, Distance, Active Time)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMetricItem(Icons.local_fire_department_rounded, const Color(0xFFFF5252), '$calories', 'kcal', 'Calories'),
              _buildDivider(),
              _buildMetricItem(Icons.straighten_rounded, const Color(0xFF00B0FF), distance.toStringAsFixed(1), 'km', 'Distance'),
              _buildDivider(),
              _buildMetricItem(Icons.timer_rounded, const Color(0xFFFFD700), '$activeMins', 'min', 'Active Time'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(width: 1, height: 38, color: Colors.white.withOpacity(0.08));
  }

  Widget _buildMetricItem(IconData icon, Color color, String value, String unit, String label) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 4),
            Text(
              value,
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 2),
            Text(unit, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11)),
          ],
        ),
        const SizedBox(height: 3),
        Text(label, style: const TextStyle(color: Color(0xFF7A8B99), fontSize: 11)),
      ],
    );
  }

  // ── 4. 7-Day Consistency & Streak Bar ──────────────────────────────────────
  Widget _buildWeeklyStreakStrip(int todaySteps, int goal) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final currentDayIndex = DateTime.now().weekday - 1; // 0 for Mon, 6 for Sun

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF101920),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'Weekly Consistency',
                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
              ),
              Text(
                '7-Day Streak Active 🔥',
                style: TextStyle(color: Color(0xFFFF5252), fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final isPast = i < currentDayIndex;
              final isToday = i == currentDayIndex;
              final hitGoal = isPast || (isToday && todaySteps >= goal);

              return Column(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isToday
                          ? const Color(0xFF00E676).withOpacity(0.2)
                          : hitGoal
                              ? const Color(0xFF14241E)
                              : const Color(0xFF141E24),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isToday
                            ? const Color(0xFF00E676)
                            : hitGoal
                                ? const Color(0xFF00E676).withOpacity(0.4)
                                : Colors.white10,
                        width: isToday ? 2 : 1,
                      ),
                    ),
                    child: Center(
                      child: isToday
                          ? const Text('🔥', style: TextStyle(fontSize: 16))
                          : hitGoal
                              ? const Icon(Icons.check_rounded, color: Color(0xFF00E676), size: 18)
                              : Text(
                                  days[i][0],
                                  style: const TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    days[i],
                    style: TextStyle(
                      color: isToday ? const Color(0xFF00E676) : const Color(0xFF7A8B99),
                      fontSize: 11,
                      fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  // ── 5. Friends Live Ticker with One-Tap Cheers ─────────────────────────────
  Widget _buildFriendsTicker(BuildContext context, AsyncValue<dynamic> friendsAsync) {
    final friends = friendsAsync.valueOrNull ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Friends Activity',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            GestureDetector(
              onTap: () => context.go('/community'),
              child: const Text(
                'View Leaderboard',
                style: TextStyle(color: Color(0xFF00E676), fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 104,
          child: friends.isEmpty
              ? const Center(child: Text('No friends active yet', style: TextStyle(color: Colors.white54)))
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: friends.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final f = friends[i];
                    return Container(
                      width: 154,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF101920),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white.withOpacity(0.06)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 13,
                                backgroundColor: const Color(0xFF1E2E38),
                                child: Text(
                                  f.name[0],
                                  style: const TextStyle(color: Color(0xFF00E676), fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  f.name,
                                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${f.todaySteps}',
                                    style: const TextStyle(color: Color(0xFF00E676), fontSize: 13, fontWeight: FontWeight.bold),
                                  ),
                                  const Text('steps', style: TextStyle(color: Colors.white38, fontSize: 10)),
                                ],
                              ),
                              // Multi-cheer interactive button
                              GestureDetector(
                                onTap: () => _sendCheer(context, f.name),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1E2E38),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.white10),
                                  ),
                                  child: const Text('👏 Cheer', style: TextStyle(fontSize: 11, color: Colors.white70)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _sendCheer(BuildContext context, String friendName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Text('🎉', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Sent High-Five to $friendName! (+5 Social XP)',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF14241E),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFF00E676), width: 1),
        ),
      ),
    );
  }

  // ── 6. Daily Quests with Interactive Claim Button ─────────────────────────
  Widget _buildDailyQuests(BuildContext context, AsyncValue<dynamic> questsAsync) {
    final quests = questsAsync.valueOrNull ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Daily Missions',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            GestureDetector(
              onTap: () => context.go('/challenges'),
              child: const Text(
                'All Challenges',
                style: TextStyle(color: Color(0xFF00E676), fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...quests.map((q) {
          final isClaimed = _claimedQuestIds.contains(q.id) || q.isClaimed;
          final isCompleted = q.isCompleted;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF101920),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isClaimed
                    ? Colors.white.withOpacity(0.04)
                    : isCompleted
                        ? const Color(0xFF00E676).withOpacity(0.35)
                        : Colors.white.withOpacity(0.06),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isCompleted ? const Color(0xFF00E676).withOpacity(0.18) : const Color(0xFF1E2E38),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    color: isCompleted ? const Color(0xFF00E676) : const Color(0xFF7A8B99),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        q.title,
                        style: TextStyle(
                          color: isClaimed ? Colors.white54 : Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          decoration: isClaimed ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        q.description,
                        style: const TextStyle(color: Color(0xFF7A8B99), fontSize: 11),
                      ),
                    ],
                  ),
                ),

                // Claim or XP Badge
                if (isCompleted && !isClaimed)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00E676),
                      foregroundColor: Colors.black,
                      minimumSize: const Size(68, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => _claimQuest(context, q),
                    child: const Text('CLAIM', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isClaimed ? Colors.white10 : const Color(0xFFFFD700).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isClaimed ? 'Claimed ✓' : '+${q.rewardXp} XP',
                      style: TextStyle(
                        color: isClaimed ? Colors.white38 : const Color(0xFFFFD700),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  void _claimQuest(BuildContext context, dynamic q) {
    setState(() {
      _claimedQuestIds.add(q.id);
    });

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF141E24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            const Text('🎉', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            const Text(
              'Mission Accomplished!',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'You completed "${q.title}" and unlocked rewards!',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF7A8B99), fontSize: 13),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('+${q.rewardXp} XP', style: const TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('+${q.rewardCoins} 🪙 Coins', style: const TextStyle(color: Color(0xFF00E676), fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E676),
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Collect & Continue', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // ── 7. Live Squad Clash (Team vs Team) ────────────────────────────────────
  Widget _buildBattleSnippet(BuildContext context, AsyncValue<dynamic> battleAsync) {
    final battle = battleAsync.valueOrNull;
    if (battle == null) return const SizedBox.shrink();

    final total = battle.teamA.weeklySteps + battle.teamB.weeklySteps;
    final ratioA = total > 0 ? (battle.teamA.weeklySteps / total) : 0.5;

    return GestureDetector(
      onTap: () => context.go('/community'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF221430), Color(0xFF101920)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFFF3D71).withOpacity(0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.shield_rounded, color: Color(0xFFFF3D71), size: 18),
                    const SizedBox(width: 6),
                    const Text(
                      'Live Squad Clash',
                      style: TextStyle(color: Color(0xFFFF3D71), fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Text(
                  '${battle.endsInHours}h left in round',
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      battle.teamA.name,
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${battle.teamA.weeklySteps.toString()} steps',
                      style: const TextStyle(color: Color(0xFF00E676), fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const Text('VS', style: TextStyle(color: Color(0xFFFF3D71), fontWeight: FontWeight.w900, fontSize: 16)),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      battle.teamB.name,
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${battle.teamB.weeklySteps.toString()} steps',
                      style: const TextStyle(color: Color(0xFFFF9100), fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 8,
                child: Row(
                  children: [
                    Expanded(flex: (ratioA * 100).toInt(), child: Container(color: const Color(0xFF00E676))),
                    Expanded(flex: ((1 - ratioA) * 100).toInt(), child: Container(color: const Color(0xFFFF9100))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Quick Goal Editor Bottom Sheet ─────────────────────────────────────────
  void _showEditGoalBottomSheet(BuildContext context, int currentGoal) {
    double tempGoal = currentGoal.toDouble().clamp(4000.0, 20000.0);

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF101920),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Customize Step Goal', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white54)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text('Set a daily target that challenges and motivates you:', style: TextStyle(color: Color(0xFF7A8B99), fontSize: 13)),
                  const SizedBox(height: 20),
                  Center(
                    child: Text(
                      '${tempGoal.toInt()} Steps / day',
                      style: const TextStyle(color: Color(0xFF00E676), fontSize: 26, fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Slider(
                    value: tempGoal,
                    min: 4000,
                    max: 20000,
                    divisions: 16,
                    activeColor: const Color(0xFF00E676),
                    inactiveColor: const Color(0xFF1E2E38),
                    onChanged: (val) {
                      setSheetState(() => tempGoal = val);
                    },
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00E676),
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      ref.read(stepTrackerProvider.notifier).setStepGoal(tempGoal.toInt());
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Daily target updated to ${tempGoal.toInt()} steps!')),
                      );
                    },
                    child: const Text('Save Target', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ── Coin Shop Preview Dialog ───────────────────────────────────────────────
  void _showCoinShopDialog(BuildContext context, int coins) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF141E24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            const Icon(Icons.monetization_on, color: Color(0xFFFFD700)),
            const SizedBox(width: 8),
            Text('$coins Coins Available', style: const TextStyle(color: Colors.white, fontSize: 17)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('Earn coins by completing daily missions, walking streaks, and winning group battles.', style: TextStyle(color: Color(0xFF7A8B99), fontSize: 13)),
            SizedBox(height: 14),
            Text('Use coins in your Profile to unlock:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
            SizedBox(height: 6),
            Text('• Cyber Runner skins\n• Neon profile auras\n• Legendary titles & accessories', style: TextStyle(color: Color(0xFF00E676), fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E676)),
            onPressed: () {
              Navigator.pop(context);
              context.go('/profile');
            },
            child: const Text('Visit Wardrobe', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // ── Notification Bottom Sheet ──────────────────────────────────────────────
  void _showNotificationSheet(BuildContext context, AsyncValue<dynamic> notificationsAsync) {
    final alerts = notificationsAsync.valueOrNull ?? [];
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF101920),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Smart Health Updates', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white54)),
                ],
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: alerts.length,
                  separatorBuilder: (_, __) => const Divider(color: Colors.white10),
                  itemBuilder: (context, i) {
                    final item = alerts[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF1E2E38),
                        child: Icon(
                          item.type == 'FRIEND_UPDATE' ? Icons.person : Icons.notifications_active,
                          color: const Color(0xFF00E676),
                          size: 18,
                        ),
                      ),
                      title: Text(item.title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                      subtitle: Text(item.body, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      trailing: Text(item.time, style: const TextStyle(color: Colors.white38, fontSize: 10)),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
