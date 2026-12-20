import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/models/health_profile.dart';
import '../../../../core/providers/activity_provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/gamification_provider.dart';
import '../../../../core/providers/health_profile_provider.dart'
    show healthProfileProvider;
import '../../../../core/services/health_calculator.dart';
import '../../../../core/services/profile_health_insights.dart';
import '../../../../core/services/step_tracker_service.dart';

// ── Design Tokens (Charcoal Grey & Light Grey Architectural) ─────────────────
const _bgCanvas = Color(0xFF161719);
const _cardSurface = Color(0xFF202226);
const _cardElevated = Color(0xFF2A2D32);
const _violetPrimary = Color(0xFFD0D4DC); // Platinum Light Grey primary
const _violetGlow = Color(0xFFE2E4E9); // Crisp Light Grey highlight
const _violetSoft = Color(0xFFB8BCC6); // Soft Ash Light Grey
const _cyanAccent = Color(0xFFD4D8E0); // Silver Grey for Distance
const _emeraldAccent = Color(0xFF4ADE80); // Subtle status green when goal met
const _coralAccent = Color(0xFFB8BCC6); // Ash Grey for Calories
const _amberAccent = Color(0xFFFBBF24);
const _mutedText = Color(0xFF8D929C);

String _formatNumber(int value) => value.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  late final AnimationController _sweepController;

  int _selectedDayIndex = 6; // Default to Today (last of 7 days)

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    )..forward();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOutSine),
    );

    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _pulseController.dispose();
    _sweepController.dispose();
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
    final weeklyAsync = ref.watch(activityHistoryProvider(7));
    final profile = ref.watch(healthProfileProvider).valueOrNull;
    final gamification = ref.watch(gamificationStatsProvider).valueOrNull;
    final goal = stepState.stepGoal > 0 ? stepState.stepGoal : 10000;

    return Scaffold(
      backgroundColor: _bgCanvas,
      body: Stack(
        children: [
          // Ambient breathing aurora background
          _AmbientAuroraBackground(pulseAnimation: _pulseAnimation),

          // Main scrollable content
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              color: _violetGlow,
              backgroundColor: _cardElevated,
              onRefresh: () async {
                HapticFeedback.mediumImpact();
                ref.invalidate(activityHistoryProvider(7));
                ref.invalidate(healthProfileProvider);
                ref.invalidate(gamificationStatsProvider);
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 132),
                children: [
                  _StaggeredEntrance(
                    controller: _entranceController,
                    start: 0.0,
                    end: 0.40,
                    child: _buildHomeHeader(
                      context,
                      user,
                      streak: gamification?.currentStreak ?? 0,
                      xpProgress: gamification?.xpProgress ?? 0.65,
                      isLive: stepState.isTracking,
                    ),
                  ),
                  if (stepState.error != null) ...[
                    const SizedBox(height: 18),
                    _StaggeredEntrance(
                      controller: _entranceController,
                      start: 0.08,
                      end: 0.48,
                      child: _buildStepTrackingNotice(stepState.error!),
                    ),
                  ],
                  const SizedBox(height: 24),
                  _StaggeredEntrance(
                    controller: _entranceController,
                    start: 0.12,
                    end: 0.58,
                    child: _buildHeroStepCard(
                      context,
                      steps: stepState.todaySteps,
                      goal: goal,
                      progress: stepState.progressPercent,
                      isLive: stepState.isTracking,
                    ),
                  ),
                  const SizedBox(height: 26),
                  _StaggeredEntrance(
                    controller: _entranceController,
                    start: 0.24,
                    end: 0.70,
                    child: _buildActivitySection(context, stepState),
                  ),
                  const SizedBox(height: 22),
                  _StaggeredEntrance(
                    controller: _entranceController,
                    start: 0.36,
                    end: 0.84,
                    child: _buildWeeklyOverviewCard(
                      context,
                      weeklyAsync,
                      stepState.todaySteps,
                      goal,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _StaggeredEntrance(
                    controller: _entranceController,
                    start: 0.48,
                    end: 0.98,
                    child: _buildBmiTrackerCard(
                      context,
                      profile,
                      stepState.todaySteps,
                      goal,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 1. Top Atmospheric Header ──────────────────────────────────────────────
  Widget _buildHomeHeader(
    BuildContext context,
    dynamic user, {
    required int streak,
    required double xpProgress,
    required bool isLive,
  }) {
    return Row(
      children: [
        _BouncyTapCard(
          onTap: () => context.go('/profile'),
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 50,
                height: 50,
                child: CircularProgressIndicator(
                  value: xpProgress.clamp(0.05, 1.0),
                  strokeWidth: 2.5,
                  strokeCap: StrokeCap.round,
                  backgroundColor: Colors.white.withOpacity(0.08),
                  valueColor: const AlwaysStoppedAnimation(_violetGlow),
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF31343B), Color(0xFF202226)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: _violetGlow.withOpacity(0.28),
                    width: 1,
                  ),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: _violetSoft,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _getTimeGreeting(),
                style: const TextStyle(
                  color: _mutedText,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                user?.name ?? 'Welcome back',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        ),
        if (streak > 0) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFF9100).withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFFF9100).withOpacity(0.32),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.local_fire_department_rounded,
                  color: Color(0xFFFF9A67),
                  size: 15,
                ),
                const SizedBox(width: 4),
                Text(
                  '${streak}d',
                  style: const TextStyle(
                    color: Color(0xFFFFC19E),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
        ],
        _LiveSensorBadge(isLive: isLive, pulseAnimation: _pulseAnimation),
      ],
    );
  }

  // ── 2. Hero Step Chronograph Card ──────────────────────────────────────────
  Widget _buildHeroStepCard(
    BuildContext context, {
    required int steps,
    required int goal,
    required double progress,
    required bool isLive,
  }) {
    final targetRatio = (progress / 100).clamp(0.0, 1.0);
    final remaining = (goal - steps).clamp(0, goal);
    final goalReached = steps >= goal;

    return AnimatedBuilder(
      animation: Listenable.merge([_pulseController, _sweepController]),
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: const LinearGradient(
              colors: [
                Color(0xFF2C2F36),
                Color(0xFF212328),
                Color(0xFF1B1C20),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: (goalReached ? _emeraldAccent : _violetGlow)
                  .withOpacity(0.24),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: (goalReached ? _emeraldAccent : _violetGlow)
                    .withOpacity(0.08 * _pulseAnimation.value),
                blurRadius: 34,
                spreadRadius: -4,
                offset: const Offset(0, 14),
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.45),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: Stack(
              children: [
                // Subtle diagonal light sweep across the hero card
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _ShimmerSweepPainter(
                        progress: _sweepController.value,
                        color: goalReached ? _emeraldAccent : _violetSoft,
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                  child: Column(
                    children: [
                      // Top Bar inside Hero
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.06),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.08),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.directions_walk_rounded,
                                  size: 14,
                                  color:
                                      goalReached ? _emeraldAccent : _violetSoft,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'DAILY MOVEMENT',
                                  style: TextStyle(
                                    color: goalReached
                                        ? _emeraldAccent
                                        : const Color(0xFFE2E4E9),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          _BouncyTapCard(
                            onTap: () => _showEditGoalBottomSheet(context, goal),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 11, vertical: 6),
                              decoration: BoxDecoration(
                                color: _violetPrimary.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _violetGlow.withOpacity(0.35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.tune_rounded,
                                    color: _violetSoft,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Goal ${_formatNumber(goal)}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      // Animated Chronograph Step Ring
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: targetRatio),
                        duration: const Duration(milliseconds: 1000),
                        curve: Curves.easeOutCubic,
                        builder: (context, animatedRatio, _) {
                          return SizedBox(
                            width: 218,
                            height: 218,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CustomPaint(
                                  size: const Size(218, 218),
                                  painter: _HeroStepRingPainter(
                                    progressRatio: animatedRatio,
                                    glowPulse: _pulseAnimation.value,
                                    goalReached: goalReached,
                                  ),
                                ),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TweenAnimationBuilder<double>(
                                      tween: Tween<double>(
                                        begin: 0,
                                        end: steps.toDouble(),
                                      ),
                                      duration:
                                          const Duration(milliseconds: 950),
                                      curve: Curves.easeOutCubic,
                                      builder: (context, animSteps, _) {
                                        return Text(
                                          _formatNumber(animSteps.round()),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 40,
                                            fontWeight: FontWeight.w800,
                                            height: 1.0,
                                            letterSpacing: -1.4,
                                            fontFeatures: [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'of ${_formatNumber(goal)} steps',
                                      style: const TextStyle(
                                        color: _mutedText,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: (goalReached
                                                ? _emeraldAccent
                                                : _violetGlow)
                                            .withOpacity(0.16),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: (goalReached
                                                  ? _emeraldAccent
                                                  : _violetGlow)
                                              .withOpacity(0.38),
                                        ),
                                      ),
                                      child: Text(
                                        goalReached
                                            ? 'GOAL COMPLETE'
                                            : '${(animatedRatio * 100).round()}% COMPLETE',
                                        style: TextStyle(
                                          color: goalReached
                                              ? _emeraldAccent
                                              : _violetSoft,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.7,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 22),

                      // Bottom Glass Pill Strip
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.24),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.06),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Icon(
                                    goalReached
                                        ? Icons.verified_rounded
                                        : Icons.flag_rounded,
                                    color: goalReached
                                        ? _emeraldAccent
                                        : _violetSoft,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      goalReached
                                          ? 'Daily target achieved!'
                                          : '${_formatNumber(remaining)} steps remaining',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFE2E4E9),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 16,
                              color: Colors.white.withOpacity(0.10),
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            Text(
                              isLive ? 'Sensor Active' : 'Paused',
                              style: TextStyle(
                                color: isLive ? _emeraldAccent : _mutedText,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── 3. Today's Activity Bento Row ──────────────────────────────────────────
  Widget _buildActivitySection(
      BuildContext context, StepTrackingState stepState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Today\'s activity',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                context.go('/activity');
              },
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Details',
                    style: TextStyle(
                      color: _violetSoft,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(width: 2),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: _violetSoft,
                    size: 12,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _AnimatedBentoStatCard(
                icon: Icons.route_rounded,
                label: 'Distance',
                unit: 'km',
                numericValue: stepState.distanceKm,
                decimals: 1,
                ratio: (stepState.distanceKm / 8.0).clamp(0.05, 1.0),
                color: _cyanAccent,
                onTap: () => context.go('/activity'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _AnimatedBentoStatCard(
                icon: Icons.local_fire_department_rounded,
                label: 'Calories',
                unit: 'kcal',
                numericValue: stepState.activeCalories,
                decimals: 0,
                ratio: (stepState.activeCalories / 500.0).clamp(0.05, 1.0),
                color: _coralAccent,
                onTap: () => context.go('/activity'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _AnimatedBentoStatCard(
                icon: Icons.timer_rounded,
                label: 'Active',
                unit: 'min',
                numericValue: stepState.activeMinutes.toDouble(),
                decimals: 0,
                ratio: (stepState.activeMinutes / 60.0).clamp(0.05, 1.0),
                color: _violetSoft,
                onTap: () => context.go('/activity'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── 4. Interactive Weekly Momentum Card ────────────────────────────────────
  Widget _buildWeeklyOverviewCard(
    BuildContext context,
    AsyncValue<List<DailyActivityEntry>> weeklyAsync,
    int todaySteps,
    int goal,
  ) {
    final entries = weeklyAsync.valueOrNull ?? const <DailyActivityEntry>[];
    final days = entries.length == 7
        ? entries
        : List.generate(7, (i) {
            final dt = DateTime.now().subtract(Duration(days: 6 - i));
            final key =
                '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
            return DailyActivityEntry(
              date: key,
              steps: i == 6 ? todaySteps : 0,
              distanceMeters: 0,
              activeCalories: 0,
              activeMinutes: 0,
            );
          });

    final totalSteps = days.fold<int>(0, (sum, e) => sum + e.steps);
    final avgSteps = (totalSteps / 7).round();
    final maxSteps =
        days.fold<int>(goal, (m, e) => e.steps > m ? e.steps : m);
    final safeSelected = _selectedDayIndex.clamp(0, days.length - 1);
    final selectedEntry = days[safeSelected];
    final goalLineRatio = maxSteps > 0 ? (goal / maxSteps).clamp(0.1, 1.0) : 0.7;

    const weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    const weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    final selectedDt = DateTime.tryParse(selectedEntry.date);
    final selectedLabel = safeSelected == days.length - 1
        ? 'Today'
        : selectedDt != null
            ? weekdayNames[(selectedDt.weekday - 1) % 7]
            : weekdayNames[safeSelected];

    return _BouncyTapCard(
      onTap: () => context.go('/activity'),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _cardSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.07)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Weekly momentum',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Tap any bar to inspect day',
                        style: TextStyle(
                          color: _mutedText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Container(
                    key: ValueKey('$safeSelected-${selectedEntry.steps}'),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _violetPrimary.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _violetGlow.withOpacity(0.32),
                      ),
                    ),
                    child: Text(
                      '$selectedLabel: ${_formatNumber(selectedEntry.steps)}',
                      style: const TextStyle(
                        color: _violetSoft,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Animated Bar Chart with Dashed Goal Line
            SizedBox(
              height: 112,
              child: Stack(
                children: [
                  // Dashed Goal Line
                  Positioned.fill(
                    bottom: 24, // leave room for weekday labels
                    child: CustomPaint(
                      painter: _DashedGoalLinePainter(
                        ratioFromBottom: goalLineRatio,
                        color: _violetSoft.withOpacity(0.28),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(days.length, (i) {
                      final entry = days[i];
                      final isToday = i == days.length - 1;
                      final isSelected = i == safeSelected;
                      final dt = DateTime.tryParse(entry.date);
                      final label = dt != null
                          ? weekdayLetters[(dt.weekday - 1) % 7]
                          : weekdayLetters[i];
                      final targetBarRatio = maxSteps > 0
                          ? (entry.steps / maxSteps).clamp(0.08, 1.0)
                          : 0.08;
                      final goalMet = entry.steps >= goal;

                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedDayIndex = i);
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween<double>(
                                      begin: 0.06,
                                      end: entry.steps == 0
                                          ? 0.10
                                          : targetBarRatio,
                                    ),
                                    duration:
                                        Duration(milliseconds: 520 + i * 75),
                                    curve: Curves.easeOutCubic,
                                    builder: (context, animHeight, _) {
                                      return FractionallySizedBox(
                                        heightFactor: animHeight,
                                        child: AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 220),
                                          width: isSelected ? 18 : 13,
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            gradient: isSelected
                                                ? LinearGradient(
                                                    colors: goalMet
                                                        ? [
                                                            _emeraldAccent,
                                                            const Color(
                                                                0xFF00B880),
                                                          ]
                                                        : [
                                                            _violetSoft,
                                                            _violetPrimary,
                                                          ],
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                  )
                                                : goalMet
                                                    ? LinearGradient(
                                                        colors: [
                                                          _emeraldAccent
                                                              .withOpacity(0.75),
                                                          _emeraldAccent
                                                              .withOpacity(0.35),
                                                        ],
                                                        begin:
                                                            Alignment.topCenter,
                                                        end: Alignment
                                                            .bottomCenter,
                                                      )
                                                    : LinearGradient(
                                                        colors: [
                                                          Colors.white
                                                              .withOpacity(0.22),
                                                          Colors.white
                                                              .withOpacity(0.08),
                                                        ],
                                                        begin:
                                                            Alignment.topCenter,
                                                        end: Alignment
                                                            .bottomCenter,
                                                      ),
                                            boxShadow: isSelected
                                                ? [
                                                    BoxShadow(
                                                      color: (goalMet
                                                              ? _emeraldAccent
                                                              : _violetGlow)
                                                          .withOpacity(0.45),
                                                      blurRadius: 10,
                                                      offset:
                                                          const Offset(0, 2),
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.white.withOpacity(0.10)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    color: isSelected || isToday
                                        ? Colors.white
                                        : _mutedText,
                                    fontSize: 11,
                                    fontWeight: isSelected || isToday
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  '${_formatNumber(totalSteps)} total',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Text(
                  ' · ',
                  style: TextStyle(color: _mutedText, fontSize: 12),
                ),
                Text(
                  'Avg ${_formatNumber(avgSteps)}/day',
                  style: const TextStyle(
                    color: _mutedText,
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _mutedText,
                  size: 18,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── 5. BMI & Goal Tracker Card ─────────────────────────────────────────────
  Widget _buildBmiTrackerCard(
    BuildContext context,
    HealthProfile? profile,
    int todaySteps,
    int dailyGoal,
  ) {
    if (profile == null ||
        profile.heightCm <= 0 ||
        profile.currentWeightKg <= 0) {
      return _BouncyTapCard(
        onTap: () => context.push('/profile/edit'),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _cardSurface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withOpacity(0.07)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _violetPrimary.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.monitor_weight_rounded,
                    color: _violetSoft, size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Add your height, weight & age to unlock BMI and personalized step goals',
                  style: TextStyle(
                    color: _mutedText,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: _mutedText, size: 18),
            ],
          ),
        ),
      );
    }

    final bmiValue =
        ProfileHealthInsights.bmi(profile.currentWeightKg, profile.heightCm);
    final category = AdultBmiCategory.fromValue(bmiValue);
    final healthyRange =
        ProfileHealthInsights.healthyWeightRange(profile.heightCm);

    final Color statusColor = switch (category) {
      AdultBmiCategory.underweight => _cyanAccent,
      AdultBmiCategory.normal => _emeraldAccent,
      AdultBmiCategory.overweight => _amberAccent,
      AdultBmiCategory.obesityI ||
      AdultBmiCategory.obesityII ||
      AdultBmiCategory.obesityIII =>
        const Color(0xFFFF6B6B),
    };

    final String genderLabel = switch (profile.gender) {
      UserGender.male => 'Male',
      UserGender.female => 'Female',
      UserGender.other => 'Other',
    };

    double goalWeightKg = profile.currentWeightKg;
    if (category == AdultBmiCategory.underweight) {
      goalWeightKg = profile.targetWeightKg > profile.currentWeightKg
          ? profile.targetWeightKg
          : healthyRange.min;
    } else if (category != AdultBmiCategory.normal) {
      goalWeightKg = (profile.targetWeightKg > 0 &&
              profile.targetWeightKg < profile.currentWeightKg)
          ? profile.targetWeightKg
          : healthyRange.max;
    } else if ((profile.targetWeightKg - profile.currentWeightKg).abs() >=
            0.5 &&
        profile.targetWeightKg >= healthyRange.min &&
        profile.targetWeightKg <= healthyRange.max) {
      goalWeightKg = profile.targetWeightKg;
    }

    final weightDiffKg = (profile.currentWeightKg - goalWeightKg).abs();
    final isUnderweight = category == AdultBmiCategory.underweight;
    final isAtTarget = weightDiffKg < 0.3;

    final kcalPer1000Steps =
        HealthCalculator.calculateActiveCalories(1000, profile.biometric);
    final kcalPerStep = kcalPer1000Steps > 0 ? kcalPer1000Steps / 1000.0 : 0.04;

    final int dailyTarget = dailyGoal > 0 ? dailyGoal : 10000;
    final int totalStepsNeeded =
        isAtTarget ? 0 : ((weightDiffKg * 7700) / kcalPerStep).round();
    final int daysNeeded = isAtTarget
        ? 0
        : isUnderweight
            ? (weightDiffKg / 0.35 * 7).ceil().clamp(7, 365)
            : (totalStepsNeeded / dailyTarget).ceil().clamp(1, 999);

    final double paceRatio = (todaySteps / dailyTarget).clamp(0.0, 1.0);
    final double bmiPosition = ((bmiValue - 15.0) / 25.0).clamp(0.0, 1.0);

    return _BouncyTapCard(
      onTap: () => context.push('/profile/bmi'),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _cardSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.07)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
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
                    color: statusColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: statusColor.withOpacity(0.28)),
                  ),
                  child: Icon(Icons.monitor_weight_rounded,
                      color: statusColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'BMI & Goal Tracker',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${profile.age != null ? '${profile.age}y · ' : ''}$genderLabel · ${profile.shortFormattedHeight} · ${profile.currentWeightKg.toStringAsFixed(1)} kg',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _mutedText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: statusColor.withOpacity(0.35)),
                  ),
                  child: Text(
                    category.label,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  bmiValue.toStringAsFixed(1),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                    letterSpacing: -1.1,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 6),
                const Padding(
                  padding: EdgeInsets.only(bottom: 4),
                  child: Text(
                    'BMI',
                    style: TextStyle(
                      color: _mutedText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'Ideal: 18.5–24.9 (${healthyRange.min.toStringAsFixed(0)}–${healthyRange.max.toStringAsFixed(0)} kg)',
                  style: const TextStyle(
                    color: _mutedText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Animated 4-zone BMI Scale
            LayoutBuilder(
              builder: (context, constraints) {
                return TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: bmiPosition),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, animPos, _) {
                    final markerLeft = (constraints.maxWidth - 14) * animPos;
                    return SizedBox(
                      height: 18,
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 14,
                                  child:
                                      Container(height: 7, color: _cyanAccent),
                                ),
                                Expanded(
                                  flex: 26,
                                  child: Container(
                                      height: 7, color: _emeraldAccent),
                                ),
                                Expanded(
                                  flex: 20,
                                  child:
                                      Container(height: 7, color: _amberAccent),
                                ),
                                Expanded(
                                  flex: 40,
                                  child: Container(
                                      height: 7,
                                      color: const Color(0xFFFF6B6B)),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            left: markerLeft,
                            child: Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: _cardSurface, width: 2.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: statusColor.withOpacity(0.6),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF161719),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.05)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isAtTarget
                              ? 'In healthy range · Maintain ${goalWeightKg.toStringAsFixed(1)} kg'
                              : isUnderweight
                                  ? 'Target: ${goalWeightKg.toStringAsFixed(1)} kg (+${weightDiffKg.toStringAsFixed(1)} kg) · ~$daysNeeded days'
                                  : 'Target: ${goalWeightKg.toStringAsFixed(1)} kg (−${weightDiffKg.toStringAsFixed(1)} kg) · ~$daysNeeded days',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: _mutedText, size: 16),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAtTarget
                        ? 'Keep walking ${_formatNumber(dailyTarget)} steps/day to stay on track.'
                        : isUnderweight
                            ? 'Walk ${_formatNumber(dailyTarget)} steps/day with a balanced calorie surplus.'
                            : 'Walk ~${_formatNumber(totalStepsNeeded)} total steps (${_formatNumber(dailyTarget)}/day) to reach goal.',
                    style: const TextStyle(
                      color: _mutedText,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: paceRatio),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, animPace, _) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: animPace,
                          minHeight: 6,
                          backgroundColor: Colors.white.withOpacity(0.08),
                          valueColor: AlwaysStoppedAnimation(statusColor),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Today: ${_formatNumber(todaySteps)} / ${_formatNumber(dailyTarget)} steps',
                        style: const TextStyle(
                          color: Color(0xFFB8BCC6),
                          fontSize: 11,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        '${(paceRatio * 100).toInt()}%',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Permission / Tracking Notice ───────────────────────────────────────────
  Widget _buildStepTrackingNotice(String message) {
    final needsSettings = message.toLowerCase().contains('permission');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2D32),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF34383E)),
      ),
      child: Row(
        children: [
          const Icon(Icons.directions_walk_rounded,
              color: Color(0xFFFF8A80), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
          if (needsSettings)
            const TextButton(
              onPressed: openAppSettings,
              child: Text(
                'Settings',
                style: TextStyle(
                  color: _violetSoft,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Modernized Goal Editor Bottom Sheet ────────────────────────────────────
  void _showEditGoalBottomSheet(BuildContext context, int currentGoal) {
    double tempGoal = currentGoal.toDouble().clamp(4000.0, 20000.0);
    const presets = [6000, 8000, 10000, 12000, 15000];

    showModalBottomSheet(
      context: context,
      backgroundColor: _cardSurface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                24 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Daily Step Target',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded,
                            color: Colors.white54),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Choose a sustainable daily target to build momentum.',
                    style: TextStyle(color: _mutedText, fontSize: 13),
                  ),
                  const SizedBox(height: 22),
                  Center(
                    child: Text(
                      '${_formatNumber(tempGoal.toInt())} steps',
                      style: const TextStyle(
                        color: _violetSoft,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: _violetPrimary,
                      inactiveTrackColor: Colors.white.withOpacity(0.10),
                      thumbColor: Colors.white,
                      overlayColor: _violetGlow.withOpacity(0.22),
                      trackHeight: 6,
                    ),
                    child: Slider(
                      value: tempGoal,
                      min: 4000,
                      max: 20000,
                      divisions: 16,
                      onChanged: (val) {
                        HapticFeedback.selectionClick();
                        setSheetState(() => tempGoal = val);
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: presets.map((p) {
                      final active = tempGoal.toInt() == p;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setSheetState(() => tempGoal = p.toDouble());
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 7),
                          decoration: BoxDecoration(
                            color: active
                                ? _violetPrimary
                                : Colors.white.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: active
                                  ? _violetSoft
                                  : Colors.white.withOpacity(0.08),
                            ),
                          ),
                            child: Text(
                            '${p ~/ 1000}k',
                            style: TextStyle(
                              color: active ? _bgCanvas : _mutedText,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _violetGlow,
                        foregroundColor: _bgCanvas,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        ref
                            .read(stepTrackerProvider.notifier)
                            .setStepGoal(tempGoal.toInt());
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Daily target updated to ${_formatNumber(tempGoal.toInt())} steps',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            backgroundColor: _cardElevated,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: const Text(
                        'Save Target',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Staggered Entrance Wrapper
// ─────────────────────────────────────────────────────────────────────────────
class _StaggeredEntrance extends StatelessWidget {
  final AnimationController controller;
  final double start;
  final double end;
  final Widget child;

  const _StaggeredEntrance({
    required this.controller,
    required this.start,
    required this.end,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(
      parent: controller,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return AnimatedBuilder(
      animation: curve,
      builder: (context, _) {
        final v = curve.value;
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - v)),
            child: child,
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tactile Spring-Press Card
// ─────────────────────────────────────────────────────────────────────────────
class _BouncyTapCard extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _BouncyTapCard({required this.child, required this.onTap});

  @override
  State<_BouncyTapCard> createState() => _BouncyTapCardState();
}

class _BouncyTapCardState extends State<_BouncyTapCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.972 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Animated Bento Metric Tile
// ─────────────────────────────────────────────────────────────────────────────
class _AnimatedBentoStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String unit;
  final double numericValue;
  final int decimals;
  final double ratio;
  final Color color;
  final VoidCallback onTap;

  const _AnimatedBentoStatCard({
    required this.icon,
    required this.label,
    required this.unit,
    required this.numericValue,
    required this.decimals,
    required this.ratio,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _BouncyTapCard(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 132),
        padding: const EdgeInsets.fromLTRB(13, 14, 13, 12),
        decoration: BoxDecoration(
          color: _cardSurface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withOpacity(0.065)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.24),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color.withOpacity(0.14),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: color.withOpacity(0.25)),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 14),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: numericValue),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, animVal, _) {
                final text = decimals == 0
                    ? animVal.round().toString()
                    : animVal.toStringAsFixed(decimals);
                return Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                );
              },
            ),
            const SizedBox(height: 2),
            Text(
              '$label · $unit',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _mutedText,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 10),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: ratio),
              duration: const Duration(milliseconds: 850),
              curve: Curves.easeOutCubic,
              builder: (context, animRatio, _) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: animRatio,
                    minHeight: 3.5,
                    backgroundColor: Colors.white.withOpacity(0.07),
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Live Sensor Pulse Badge
// ─────────────────────────────────────────────────────────────────────────────
class _LiveSensorBadge extends StatelessWidget {
  final bool isLive;
  final Animation<double> pulseAnimation;

  const _LiveSensorBadge({
    required this.isLive,
    required this.pulseAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = isLive ? _emeraldAccent : _mutedText;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: badgeColor.withOpacity(0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: pulseAnimation,
            builder: (context, _) {
              return Transform.scale(
                scale: isLive ? pulseAnimation.value : 1.0,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: badgeColor,
                    boxShadow: isLive
                        ? [
                            BoxShadow(
                              color: _emeraldAccent.withOpacity(0.7),
                              blurRadius: 6,
                            ),
                          ]
                        : null,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 6),
          Text(
            isLive ? 'LIVE' : 'IDLE',
            style: TextStyle(
              color: badgeColor,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Ambient Breathing Aurora Background
// ─────────────────────────────────────────────────────────────────────────────
class _AmbientAuroraBackground extends StatelessWidget {
  final Animation<double> pulseAnimation;

  const _AmbientAuroraBackground({required this.pulseAnimation});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulseAnimation,
      builder: (context, _) {
        final scale = pulseAnimation.value;
        return IgnorePointer(
          child: Stack(
            children: [
              Positioned(
                top: -90,
                right: -70,
                child: Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 300,
                    height: 300,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          _violetPrimary.withOpacity(0.16),
                          _violetGlow.withOpacity(0.05),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 320,
                left: -100,
                child: Transform.scale(
                  scale: 2.0 - scale,
                  child: Container(
                    width: 260,
                    height: 260,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          _cyanAccent.withOpacity(0.08),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 90,
                right: -60,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _emeraldAccent.withOpacity(0.06),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Custom Chronograph Step Ring Painter
// ─────────────────────────────────────────────────────────────────────────────
class _HeroStepRingPainter extends CustomPainter {
  final double progressRatio;
  final double glowPulse;
  final bool goalReached;

  const _HeroStepRingPainter({
    required this.progressRatio,
    required this.glowPulse,
    required this.goalReached,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 34) / 2;
    const strokeWidth = 14.0;
    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progressRatio;

    // 1. Subtle perimeter chronograph tick marks
    const tickCount = 48;
    final tickOuter = radius + 14;
    final tickInner = radius + 10;
    for (int i = 0; i < tickCount; i++) {
      final t = i / tickCount;
      final angle = startAngle + 2 * math.pi * t;
      final isLit = t <= progressRatio && progressRatio > 0.01;
      final paint = Paint()
        ..strokeWidth = i % 4 == 0 ? 2.0 : 1.2
        ..strokeCap = StrokeCap.round
        ..color = isLit
            ? (goalReached ? _emeraldAccent : _violetSoft).withOpacity(0.75)
            : Colors.white.withOpacity(i % 4 == 0 ? 0.16 : 0.07);

      final p1 = Offset(
        center.dx + tickInner * math.cos(angle),
        center.dy + tickInner * math.sin(angle),
      );
      final p2 = Offset(
        center.dx + tickOuter * math.cos(angle),
        center.dy + tickOuter * math.sin(angle),
      );
      canvas.drawLine(p1, p2, paint);
    }

    // 2. Dark recessed track
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = Colors.white.withOpacity(0.06);
    canvas.drawCircle(center, radius, trackPaint);

    if (progressRatio <= 0.002) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final colors = goalReached
        ? const [
            Color(0xFF4ADE80),
            Color(0xFFE2E4E9),
            Color(0xFF4ADE80),
          ]
        : const [
            Color(0xFF8D929C),
            Color(0xFFE2E4E9),
            Color(0xFFF5F6F8),
            Color(0xFF8D929C),
          ];

    final gradient = SweepGradient(
      startAngle: 0.0,
      endAngle: 2 * math.pi,
      colors: colors,
      transform: const GradientRotation(-math.pi / 2),
    );

    // 3. Ambient bloom pass
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 5
      ..strokeCap = StrokeCap.round
      ..shader = gradient.createShader(rect)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10 * glowPulse);
    canvas.drawArc(rect, startAngle, sweepAngle, false, glowPaint);

    // 4. Crisp gradient arc
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = gradient.createShader(rect);
    canvas.drawArc(rect, startAngle, sweepAngle, false, arcPaint);

    // 5. Glowing orbital tip bead
    final tipAngle = startAngle + sweepAngle;
    final tipCenter = Offset(
      center.dx + radius * math.cos(tipAngle),
      center.dy + radius * math.sin(tipAngle),
    );
    final tipGlow = Paint()
      ..color = (goalReached ? _emeraldAccent : _cyanAccent)
          .withOpacity(0.55 * glowPulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(tipCenter, 7.5 * glowPulse, tipGlow);

    canvas.drawCircle(tipCenter, 4.2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _HeroStepRingPainter oldDelegate) {
    return oldDelegate.progressRatio != progressRatio ||
        oldDelegate.glowPulse != glowPulse ||
        oldDelegate.goalReached != goalReached;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Diagonal Specular Shimmer Sweep Painter
// ─────────────────────────────────────────────────────────────────────────────
class _ShimmerSweepPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _ShimmerSweepPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final dx = -size.width + (size.width * 3 * progress);
    final rect = Rect.fromLTWH(dx, 0, size.width * 0.55, size.height);
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          color.withOpacity(0.06),
          Colors.white.withOpacity(0.04),
          Colors.transparent,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);

    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _ShimmerSweepPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dashed Goal Reference Line Painter for Weekly Chart
// ─────────────────────────────────────────────────────────────────────────────
class _DashedGoalLinePainter extends CustomPainter {
  final double ratioFromBottom;
  final Color color;

  const _DashedGoalLinePainter({
    required this.ratioFromBottom,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * (1.0 - ratioFromBottom.clamp(0.05, 0.95));
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.1;

    const dashWidth = 5.0;
    const dashSpace = 4.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + dashWidth, size.width), y),
        paint,
      );
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedGoalLinePainter oldDelegate) {
    return oldDelegate.ratioFromBottom != ratioFromBottom ||
        oldDelegate.color != color;
  }
}
