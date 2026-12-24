import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/home_ui.dart';
import '../../../../core/models/challenge_models.dart';
import '../../../../core/providers/challenges_provider.dart';
import '../../../../core/providers/gamification_provider.dart';

String _fmtNum(int value) => value.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );

class ChallengesScreen extends ConsumerStatefulWidget {
  const ChallengesScreen({super.key});

  @override
  ConsumerState<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends ConsumerState<ChallengesScreen> {
  String _selectedFilter = 'ALL';

  @override
  Widget build(BuildContext context) {
    final challengesAsync = ref.watch(challengesProvider);
    final gamification = ref.watch(gamificationStatsProvider).valueOrNull;
    final claimedIds = ref.watch(claimedChallengesProvider);
    final allChallenges = challengesAsync.valueOrNull ?? const <FitnessChallengeItem>[];

    final filtered = _selectedFilter == 'ALL'
        ? allChallenges
        : allChallenges.where((c) => c.category == _selectedFilter).toList();

    final completedCount = allChallenges
        .where((c) => c.isCompleted || c.currentProgress >= c.target)
        .length;
    final readyToClaimCount = allChallenges
        .where((c) =>
            (c.isCompleted || c.currentProgress >= c.target) &&
            !claimedIds.contains(c.id))
        .length;

    return Scaffold(
      backgroundColor: HomeUi.bgCanvas,
      body: HomeBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: HomeUi.emeraldDark,
            backgroundColor: HomeUi.cardSurface,
            onRefresh: () async {
              ref.invalidate(challengesProvider);
              ref.invalidate(gamificationStatsProvider);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 128),
              children: [
                // Clean Header
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Challenges',
                            style: TextStyle(
                              color: HomeUi.textPrimary,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Personalized goals synced with your daily steps',
                            style: TextStyle(
                              color: HomeUi.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (readyToClaimCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: HomeUi.mintBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: HomeUi.emeraldAccent.withOpacity(0.4)),
                        ),
                        child: Text(
                          '$readyToClaimCount ready',
                          style: const TextStyle(
                            color: HomeUi.emeraldDark,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),

                // Hero Progress & Rewards Banner
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: HomeUi.cardDecoration(radius: 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: HomeUi.amberAccent.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.emoji_events_rounded,
                                color: HomeUi.amberAccent, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Lv ${gamification?.level ?? 1} · ${gamification?.title ?? 'Novice Walker'}',
                                  style: const TextStyle(
                                    color: HomeUi.textPrimary,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$completedCount of ${allChallenges.length} challenges completed',
                                  style: const TextStyle(
                                    color: HomeUi.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: HomeUi.subtleCardDecoration(radius: 12),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.monetization_on_rounded,
                                    color: HomeUi.amberAccent, size: 15),
                                const SizedBox(width: 4),
                                Text(
                                  '${gamification?.coins ?? 0}',
                                  style: const TextStyle(
                                    color: HomeUi.textPrimary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: (gamification?.xpProgress ?? 0.0)
                              .clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor: HomeUi.cardBorder,
                          valueColor: const AlwaysStoppedAnimation(
                              HomeUi.emeraldAccent),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${gamification?.currentXp ?? 0} / ${gamification?.nextLevelXp ?? 500} XP to next level',
                            style: const TextStyle(
                                color: HomeUi.mutedText, fontSize: 11),
                          ),
                          Text(
                            '🔥 ${gamification?.currentStreak ?? 0}d streak',
                            style: const TextStyle(
                              color: HomeUi.amberAccent,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Category Filter Pills
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterPill('ALL', 'All'),
                      _buildFilterPill('DAILY', 'Daily'),
                      _buildFilterPill('STREAK', 'Streaks'),
                      _buildFilterPill('WEEKLY', 'Weekly'),
                      _buildFilterPill('MONTHLY', 'Monthly'),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                if (challengesAsync.isLoading && allChallenges.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: Center(
                      child:
                          CircularProgressIndicator(color: HomeUi.emeraldDark),
                    ),
                  )
                else if (filtered.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: HomeUi.cardDecoration(radius: 20),
                    child: const Center(
                      child: Text(
                        'No challenges in this category yet.',
                        style: TextStyle(color: HomeUi.mutedText, fontSize: 13),
                      ),
                    ),
                  )
                else
                  ...filtered.map(
                    (item) => _buildChallengeCard(
                      context,
                      item,
                      isClaimed: claimedIds.contains(item.id),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterPill(String key, String label) {
    final isSelected = _selectedFilter == key;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
        decoration: HomeUi.subtleCardDecoration(
          radius: 20,
          color: isSelected ? HomeUi.emeraldDark : HomeUi.cardSurface,
          borderColor: isSelected ? HomeUi.emeraldDark : HomeUi.cardBorder,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : HomeUi.textSecondary,
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  IconData _categoryIcon(String category) => switch (category) {
        'DAILY' => Icons.directions_walk_rounded,
        'STREAK' => Icons.local_fire_department_rounded,
        'WEEKLY' => Icons.calendar_view_week_rounded,
        'MONTHLY' => Icons.emoji_events_rounded,
        _ => Icons.bolt_rounded,
      };

  Widget _buildChallengeCard(
    BuildContext context,
    FitnessChallengeItem item, {
    required bool isClaimed,
  }) {
    final isCompleted = item.isCompleted || item.currentProgress >= item.target;
    final percent = (item.progressRatio * 100).round();
    final Color accent = isCompleted ? HomeUi.emeraldDark : HomeUi.tealAccent;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: HomeUi.cardDecoration(
        radius: 20,
        borderColor: isCompleted ? HomeUi.emeraldAccent.withOpacity(0.45) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isCompleted
                      ? HomeUi.mintBg
                      : HomeUi.tealAccent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isCompleted
                      ? Icons.check_circle_rounded
                      : _categoryIcon(item.category),
                  color: accent,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        color: HomeUi.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.description,
                      style: const TextStyle(
                        color: HomeUi.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Reward Pills
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: HomeUi.amberAccent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '+${item.rewardXp} XP',
                  style: const TextStyle(
                    color: HomeUi.amberAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: HomeUi.skyAccent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '+${item.rewardCoins} coins',
                  style: const TextStyle(
                    color: HomeUi.skyAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '$percent%',
                style: TextStyle(
                  color: accent,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: item.progressRatio,
              backgroundColor: HomeUi.cardBorder,
              valueColor: AlwaysStoppedAnimation(accent),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_fmtNum(item.currentProgress.toInt())} / ${_fmtNum(item.target.toInt())} ${item.unit}',
                style: const TextStyle(color: HomeUi.mutedText, fontSize: 11.5),
              ),
              if (isCompleted && !isClaimed)
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: HomeUi.emeraldDark,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () async {
                    await ref
                        .read(claimedChallengesProvider.notifier)
                        .claim(item.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Claimed +${item.rewardXp} XP & +${item.rewardCoins} coins!',
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text(
                    'Claim Reward',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                )
              else if (isClaimed)
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_rounded,
                        color: HomeUi.emeraldDark, size: 15),
                    SizedBox(width: 4),
                    Text(
                      'Claimed',
                      style: TextStyle(
                        color: HomeUi.emeraldDark,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                )
              else
                Text(
                  '${_fmtNum(item.participantsCount)} active',
                  style: const TextStyle(color: HomeUi.mutedText, fontSize: 11),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
