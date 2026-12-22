import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/models/health_profile.dart';
import '../../../../core/models/meal_checkin.dart';
import '../../../../core/providers/activity_provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/gamification_provider.dart';
import '../../../../core/providers/health_profile_provider.dart'
    show healthProfileProvider;
import '../../../../core/providers/meal_checkin_provider.dart';
import '../../../../core/services/health_calculator.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/profile_health_insights.dart';
import '../../../../core/services/step_tracker_service.dart';
import '../../../../core/widgets/tracking_logs_sheet.dart';
import '../widgets/meal_balance_section.dart';

// ── Design Tokens (Deep Forest Charcoal & Mint Emerald) ─────────────────────
const _bgCanvas = Color(0xFF0C120E);
const _cardSurface = Color(0xFF141E18);
const _cardElevated = Color(0xFF1B2820);
const _violetPrimary = Color(0xFF2CE59B);
const _violetGlow = Color(0xFF2CE59B);
const _violetSoft = Color(0xFFA7B5AC);
const _cyanAccent = Color(0xFF7DD3FC);
const _emeraldAccent = Color(0xFF2CE59B);
const _amberAccent = Color(0xFFF5A623);
const _mutedText = Color(0xFF7D8C83);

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
  StreamSubscription<MealSlot>? _mealNotifSub;

  int _selectedDayIndex = 6; // Default to Today (last of 7 days)

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pending = NotificationService().consumePendingLaunchMeal();
      if (pending != null && mounted) {
        showMealCheckinSheet(context, ref, pending);
      }
    });

    _mealNotifSub = NotificationService().onMealNotificationTap.listen((slot) {
      if (mounted) {
        showMealCheckinSheet(context, ref, slot);
      }
    });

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
    _mealNotifSub?.cancel();
    _entranceController.dispose();
    _pulseController.dispose();
    _sweepController.dispose();
    super.dispose();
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
                  const SizedBox(height: 18),
                  _StaggeredEntrance(
                    controller: _entranceController,
                    start: 0.12,
                    end: 0.54,
                    child: _buildHeroStepCard(
                      context,
                      steps: stepState.todaySteps,
                      goal: goal,
                      progress: stepState.progressPercent,
                      distanceKm: stepState.distanceKm,
                      activeCalories: stepState.activeCalories,
                      isLive: stepState.isTracking,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _StaggeredEntrance(
                    controller: _entranceController,
                    start: 0.20,
                    end: 0.66,
                    child: MealBalanceSection(
                      profile: profile,
                      todaySteps: stepState.todaySteps,
                      activeCalories: stepState.activeCalories,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _StaggeredEntrance(
                    controller: _entranceController,
                    start: 0.32,
                    end: 0.80,
                    child: _buildBmiTrackerCard(
                      context,
                      profile,
                      stepState.todaySteps,
                      goal,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _StaggeredEntrance(
                    controller: _entranceController,
                    start: 0.44,
                    end: 0.96,
                    child: _buildWeeklyOverviewCard(
                      context,
                      weeklyAsync,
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

  // ── 1. Top Header (Mockup Match) ───────────────────────────────────────────
  Widget _buildHomeHeader(
    BuildContext context,
    dynamic user, {
    required int streak,
    required double xpProgress,
    required bool isLive,
  }) {
    final now = DateTime.now();
    const months = [
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'
    ];
    final dateHeader = 'AAJ · ${now.day} ${months[now.month - 1]}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dateHeader,
                style: const TextStyle(
                  color: _mutedText,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Home',
                style: TextStyle(
                  color: Color(0xFFF3F6F4),
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
            ],
          ),
        ),
        _BouncyTapCard(
          onTap: () => showTrackingLogsSheet(context, ref),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: _cardSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.terminal_rounded, color: _emeraldAccent, size: 14),
                SizedBox(width: 5),
                Text(
                  'Logs',
                  style: TextStyle(
                    color: _emeraldAccent,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        _BouncyTapCard(
          onTap: () => context.go('/challenges'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF262014),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _amberAccent.withOpacity(0.25),
              ),
            ),
            child: Text(
              '${streak > 0 ? streak : 1} din streak',
              style: const TextStyle(
                color: _amberAccent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── 2. Hero Step Card (Mockup Match) ───────────────────────────────────────
  Widget _buildHeroStepCard(
    BuildContext context, {
    required int steps,
    required int goal,
    required double progress,
    required double distanceKm,
    required double activeCalories,
    required bool isLive,
  }) {
    final targetRatio = (progress / 100).clamp(0.0, 1.0);
    final remaining = (goal - steps).clamp(0, goal);
    final goalReached = steps >= goal;

    return _BouncyTapCard(
      onTap: () => _showEditGoalBottomSheet(context, goal),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _cardSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF233329)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: 146,
                  height: 146,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 140,
                        height: 140,
                        child: CircularProgressIndicator(
                          value: targetRatio,
                          strokeWidth: 11,
                          strokeCap: StrokeCap.round,
                          backgroundColor: const Color(0xFF233329),
                          valueColor: const AlwaysStoppedAnimation(_emeraldAccent),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatNumber(steps),
                            style: const TextStyle(
                              color: Color(0xFFF3F6F4),
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '/ ${_formatNumber(goal)} steps',
                            style: const TextStyle(
                              color: _mutedText,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 22),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'DISTANCE',
                        style: TextStyle(
                          color: _mutedText,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            distanceKm.toStringAsFixed(1),
                            style: const TextStyle(
                              color: Color(0xFFF3F6F4),
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Text(
                            'km',
                            style: TextStyle(
                              color: _mutedText,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'BURNED',
                        style: TextStyle(
                          color: _mutedText,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            activeCalories.round().toString(),
                            style: const TextStyle(
                              color: _amberAccent,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Text(
                            'kcal',
                            style: TextStyle(
                              color: _mutedText,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF183527),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                goalReached
                    ? 'Daily step target achieved! Awesome work'
                    : '${_formatNumber(remaining)} steps left for today\'s target',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _emeraldAccent,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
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
    final goalLineRatio = maxSteps > 0 ? (goal / maxSteps).clamp(0.1, 1.0) : 0.7;

    const weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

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
                const Text(
                  'WEEKLY MOMENTUM',
                  style: TextStyle(
                    color: _mutedText,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const Spacer(),
                Text(
                  'Avg ${_formatNumber(avgSteps)} steps',
                  style: const TextStyle(
                    color: _mutedText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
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
                                          width: isToday || isSelected ? 24 : 20,
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            color: isToday || isSelected
                                                ? _emeraldAccent
                                                : const Color(0xFF26533E),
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
    ref.watch(mealCheckinProvider);
    final activeKcalToday =
        HealthCalculator.calculateActiveCalories(todaySteps, profile.biometric);
    final balance = ref.read(mealCheckinProvider.notifier).evaluateTodayBalance(
          profile: profile,
          todaySteps: todaySteps,
          activeCalories: activeKcalToday,
        );
    final isGainGoal = goalWeightKg > profile.currentWeightKg + 0.3;
    final double targetStepDeficitPerDay = dailyTarget * kcalPerStep;
    final int? weeklyAvgNet = balance.weeklyAvgNetCalories;
    final double effectiveDailyDelta = isGainGoal
        ? (weeklyAvgNet != null && weeklyAvgNet > 100
            ? weeklyAvgNet.toDouble().clamp(150.0, 650.0)
            : 350.0)
        : (weeklyAvgNet != null && weeklyAvgNet < -80
            ? (-weeklyAvgNet).toDouble().clamp(
                targetStepDeficitPerDay * 0.6,
                targetStepDeficitPerDay * 2.2,
              )
            : (balance.loggedCount >= 3 && balance.netCalories < 0
                ? (-balance.netCalories).toDouble().clamp(
                    targetStepDeficitPerDay * 0.6,
                    targetStepDeficitPerDay * 2.2,
                  )
                : targetStepDeficitPerDay));

    final int daysNeeded = isAtTarget
        ? 0
        : isUnderweight && !isGainGoal
            ? (weightDiffKg / 0.35 * 7).ceil().clamp(7, 365)
            : ((weightDiffKg * 7700) / effectiveDailyDelta)
                .ceil()
                .clamp(1, 999);

    return _BouncyTapCard(
      onTap: () => context.push('/profile/bmi'),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _cardSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF233329)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'WEIGHT GOAL',
                  style: TextStyle(
                    color: _mutedText,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: _cardElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF233329)),
                  ),
                  child: Text(
                    'BMI ${bmiValue.toStringAsFixed(1)}',
                    style: const TextStyle(
                      color: Color(0xFFF3F6F4),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  profile.currentWeightKg.toStringAsFixed(1),
                  style: const TextStyle(
                    color: Color(0xFFF3F6F4),
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    '→',
                    style: TextStyle(
                      color: _mutedText,
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  goalWeightKg.toStringAsFixed(1),
                  style: const TextStyle(
                    color: _emeraldAccent,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'kg',
                  style: TextStyle(
                    color: _mutedText,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0F1712),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF1F2D24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'At your current pace',
                    style: TextStyle(
                      color: _mutedText,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAtTarget
                        ? 'Target weight achieved!'
                        : '~$daysNeeded days to goal',
                    style: const TextStyle(
                      color: Color(0xFFF3F6F4),
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAtTarget
                        ? 'Keep walking ${_formatNumber(dailyTarget)} steps/day to maintain.'
                        : 'Daily budget ${balance.dailyBudgetCalories} kcal • ${weeklyAvgNet != null ? '7-day avg ${weeklyAvgNet >= 0 ? '+' : ''}$weeklyAvgNet kcal/day' : '${_formatNumber(dailyTarget)} steps/day pace'}',
                    style: const TextStyle(
                      color: _mutedText,
                      fontSize: 11.5,
                    ),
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
