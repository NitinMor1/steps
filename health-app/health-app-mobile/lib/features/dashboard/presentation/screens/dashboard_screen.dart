import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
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
import '../widgets/meal_balance_section.dart';

// ── Design Tokens (Light Frosted Airy & Emerald-Teal) ──────────────────────
const _bgCanvas = Color(0xFFEDF2F7);
const _cardSurface = Color(0xFFFFFFFF);
const _cardElevated = Color(0xFFF4F7FA);
const _cardBorder = Color(0xFFE6ECF2);
const _textPrimary = Color(0xFF142033);
const _textSecondary = Color(0xFF475569);
const _tealAccent = Color(0xFF0D9488);
const _cyanAccent = Color(0xFF0D9488);
const _emeraldAccent = Color(0xFF10B981);
const _emeraldDark = Color(0xFF059669);
const _amberAccent = Color(0xFFF97316);
const _mutedText = Color(0xFF64748B);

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

    final screenWidth = MediaQuery.of(context).size.width;
    final bgTopOffset = -screenWidth * 0.25;

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: GoogleFonts.plusJakartaSansTextTheme(
          Theme.of(context).textTheme,
        ),
      ),
      child: Scaffold(
      backgroundColor: _bgCanvas,
      body: Stack(
        children: [
          // Exact scenic sunrise & frosted wave homepage background
          // Shifted upward so the sunrise & sitting person align right beside "Home"
          // and just above the Hero Step Card, matching the screenshot.
          Positioned(
            top: bgTopOffset,
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/home_bg.jpg',
                fit: BoxFit.fitWidth,
                alignment: Alignment.topCenter,
              ),
            ),
          ),

          // Subtle animated sunrise warmth pulse
          Positioned(
            top: 24,
            right: -10,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, _) {
                  return Transform.scale(
                    scale: _pulseAnimation.value,
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFFFDE68A).withOpacity(0.16),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Main scrollable content
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              color: _emeraldDark,
              backgroundColor: _cardSurface,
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
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 118),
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
                    const SizedBox(height: 14),
                    _StaggeredEntrance(
                      controller: _entranceController,
                      start: 0.08,
                      end: 0.48,
                      child: _buildStepTrackingNotice(stepState.error!),
                    ),
                  ],
                  const SizedBox(height: 14),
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
                  const SizedBox(height: 14),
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
                  const SizedBox(height: 14),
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
                  const SizedBox(height: 14),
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
                  const SizedBox(height: 14),
                  _StaggeredEntrance(
                    controller: _entranceController,
                    start: 0.52,
                    end: 1.0,
                    child: const MealCheckinCard(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
    );
  }

  // ── 1. Top Header (Screenshot Match) ───────────────────────────────────────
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
    const weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    final dateHeader =
        '${now.day} ${months[now.month - 1]}, ${weekdays[(now.weekday - 1) % 7]}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(
              Icons.calendar_today_rounded,
              color: Color(0xFF2C5E6B),
              size: 14,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                dateHeader,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF334155),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
            ),
           
            _BouncyTapCard(
              onTap: () => context.go('/challenges'),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.92),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withOpacity(0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: _amberAccent,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${streak > 0 ? streak : 1} day streak',
                      style: const TextStyle(
                        color: _textPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: _mutedText,
                      size: 15,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          user != null && user.name.isNotEmpty
              ? 'Hello, ${user.name.split(' ').first}!'
              : 'Hello!',
          style: const TextStyle(
            color: _textPrimary,
            fontSize: 27,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
            height: 1.08,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'Stay active, stay healthy! 💚',
          style: TextStyle(
            color: _textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.1,
          ),
        ),
      ],
    );
  }

  // ── 2. Hero Step Card (Screenshot Match) ───────────────────────────────────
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
        decoration: BoxDecoration(
          color: _cardSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.95)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withOpacity(0.06),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _HeroCardWavePainter(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                child: Row(
                  children: [
                    SizedBox(
                      width: 146,
                      height: 146,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: targetRatio),
                        duration: const Duration(milliseconds: 1100),
                        curve: Curves.easeOutCubic,
                        builder: (context, animRatio, _) {
                          final animSteps = (steps *
                                  (targetRatio > 0
                                      ? (animRatio / targetRatio)
                                      : 1.0))
                              .round()
                              .clamp(0, steps);
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 140,
                                height: 140,
                                child: CustomPaint(
                                  painter: _GradientRingPainter(
                                    progress: animRatio,
                                    trackColor: const Color(0xFFE6EBF0),
                                    startColor: const Color(0xFF0D9488),
                                    endColor: const Color(0xFF10D48E),
                                    strokeWidth: 10.5,
                                  ),
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CustomPaint(
                                    size: const Size(24, 18),
                                    painter: _SneakerIconPainter(),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    _formatNumber(animSteps),
                                    style: const TextStyle(
                                      color: _textPrimary,
                                      fontSize: 24.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.7,
                                      height: 1.05,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '/ ${_formatNumber(goal)}',
                                    style: const TextStyle(
                                      color: _textSecondary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Text(
                                    'Steps',
                                    style: TextStyle(
                                      color: _mutedText,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 118,
                      margin: const EdgeInsets.symmetric(horizontal: 14),
                      color: _cardBorder,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.location_on_rounded,
                                  color: _tealAccent,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Distance',
                                    style: TextStyle(
                                      color: _mutedText,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    '${distanceKm.toStringAsFixed(1)} km',
                                    style: const TextStyle(
                                      color: _textPrimary,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.local_fire_department_rounded,
                                  color: _amberAccent,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Burned',
                                    style: TextStyle(
                                      color: _mutedText,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    '${activeCalories.round()} kcal',
                                    style: const TextStyle(
                                      color: _textPrimary,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE6F7EE),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: Color(0xFF0F766E),
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    goalReached
                                        ? 'Daily target achieved!'
                                        : '${_formatNumber(remaining)} steps left for today!',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _textPrimary,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: _textSecondary,
                                  size: 15,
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
            ],
          ),
        ),
      ),
    );
  }

  // ── 4. Professional Weekly Momentum Card ────────────────────────────────────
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
    final goalsHit = days.where((e) => e.steps >= goal).length;
    final bestEntry = days.reduce((a, b) => a.steps >= b.steps ? a : b);
    final bestDt = DateTime.tryParse(bestEntry.date);
    final maxSteps =
        days.fold<int>(goal, (m, e) => e.steps > m ? e.steps : m);
    final safeSelected = _selectedDayIndex.clamp(0, days.length - 1);
    final selectedEntry = days[safeSelected];
    final selectedDt = DateTime.tryParse(selectedEntry.date);
    final selectedPct = goal > 0
        ? ((selectedEntry.steps / goal) * 100).round().clamp(0, 999)
        : 0;
    final selectedGoalMet = selectedEntry.steps >= goal;
    final selectedDistKm = selectedEntry.distanceMeters > 0
        ? selectedEntry.distanceMeters / 1000.0
        : selectedEntry.steps * 0.00075;
    final goalLineRatio = maxSteps > 0 ? (goal / maxSteps).clamp(0.15, 0.96) : 0.7;

    String formatAxisSteps(int val) {
      if (val <= 0) return '0';
      if (val >= 1000) {
        final k = val / 1000.0;
        return k % 1 == 0 ? '${k.toInt()}k' : '${k.toStringAsFixed(1)}k';
      }
      return '$val';
    }

    final yTopLabel = formatAxisSteps(maxSteps);
    final yMidLabel = formatAxisSteps((maxSteps / 2).round());

    const weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const monthLabels = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];

    final selectedLabel = safeSelected == days.length - 1
        ? 'Today'
        : (selectedDt != null
            ? '${weekdayLabels[(selectedDt.weekday - 1) % 7]}, ${selectedDt.day} ${monthLabels[selectedDt.month - 1]}'
            : weekdayLabels[safeSelected]);

    final bestDayLabel = bestDt != null
        ? weekdayLabels[(bestDt.weekday - 1) % 7]
        : '—';

    final goalTag = goal % 1000 == 0
        ? '${goal ~/ 1000}k goal'
        : '${(goal / 1000).toStringAsFixed(1)}k goal';

    return _BouncyTapCard(
      onTap: () => context.go('/activity'),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
          color: _cardSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.95)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withOpacity(0.06),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F7EE),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.insights_rounded,
                    color: _emeraldDark,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Weekly Momentum',
                        style: TextStyle(
                          color: _textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.25,
                        ),
                      ),
                      Text(
                        'Last 7 days · $goalsHit of 7 goals hit',
                        style: const TextStyle(
                          color: _mutedText,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F7FA),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _cardBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Avg ${_formatNumber(avgSteps)}',
                        style: const TextStyle(
                          color: _emeraldDark,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: _textSecondary,
                        size: 15,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Selected Day Inspector Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F9FC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _cardBorder),
              ),
              child: Row(
                children: [
                  Text(
                    selectedLabel,
                    style: const TextStyle(
                      color: _textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 3,
                    height: 3,
                    decoration: const BoxDecoration(
                      color: _mutedText,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_formatNumber(selectedEntry.steps)} steps',
                    style: const TextStyle(
                      color: _textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '· ${selectedDistKm.toStringAsFixed(1)} km',
                    style: const TextStyle(
                      color: _mutedText,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: selectedGoalMet
                          ? const Color(0xFFE6F7EE)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selectedGoalMet
                            ? _emeraldAccent.withOpacity(0.4)
                            : _cardBorder,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (selectedGoalMet) ...[
                          const Icon(
                            Icons.check_circle_rounded,
                            color: _emeraldDark,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          selectedGoalMet ? 'Goal Met' : '$selectedPct%',
                          style: TextStyle(
                            color:
                                selectedGoalMet ? _emeraldDark : _textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Bar Chart with Left Y-Axis Scale, Recessed Channels & Goal Line
            SizedBox(
              height: 136,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Left Y-Axis Labels
                  SizedBox(
                    width: 32,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 30),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            yTopLabel,
                            style: const TextStyle(
                              color: _mutedText,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            yMidLabel,
                            style: const TextStyle(
                              color: _mutedText,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const Text(
                            '0',
                            style: TextStyle(
                              color: _mutedText,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Stack(
                      children: [
                        // Subtle horizontal gridlines (top & mid)
                        Positioned.fill(
                          bottom: 30,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                height: 1,
                                color: const Color(0xFFF1F5F9),
                              ),
                              Container(
                                height: 1,
                                color: const Color(0xFFF1F5F9),
                              ),
                              Container(
                                height: 1,
                                color: const Color(0xFFE6ECF2),
                              ),
                            ],
                          ),
                        ),
                        Positioned.fill(
                          bottom: 30,
                          child: CustomPaint(
                            painter: _DashedGoalLinePainter(
                              ratioFromBottom: goalLineRatio,
                              color: const Color(0xFFCBD5E1),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 30 + (106 * goalLineRatio).clamp(8.0, 92.0) + 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              goalTag,
                              style: const TextStyle(
                                color: _mutedText,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: List.generate(days.length, (i) {
                            final entry = days[i];
                            final isToday = i == days.length - 1;
                            final isSelected = i == safeSelected;
                            final hitGoal = entry.steps >= goal;
                            final dt = DateTime.tryParse(entry.date);
                            final label = dt != null
                                ? weekdayLabels[(dt.weekday - 1) % 7]
                                : weekdayLabels[i];
                            final targetBarRatio = entry.steps <= 0
                                ? 0.06
                                : (entry.steps / maxSteps).clamp(0.10, 1.0);
                            final barWidth = isSelected ? 24.0 : 20.0;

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
                                        child: Stack(
                                          alignment: Alignment.bottomCenter,
                                          children: [
                                            // Recessed track channel
                                            Container(
                                              width: barWidth,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF1F5F9),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                border: Border.all(
                                                  color: isSelected
                                                      ? _emeraldAccent
                                                          .withOpacity(0.35)
                                                      : const Color(0xFFE5ECF3),
                                                  width: isSelected ? 1.0 : 0.6,
                                                ),
                                              ),
                                            ),
                                            // Animated bar
                                            TweenAnimationBuilder<double>(
                                              tween: Tween<double>(
                                                begin: 0.05,
                                                end: targetBarRatio,
                                              ),
                                              duration: Duration(
                                                  milliseconds: 480 + i * 70),
                                              curve: Curves.easeOutCubic,
                                              builder:
                                                  (context, animHeight, _) {
                                                return FractionallySizedBox(
                                                  heightFactor: animHeight,
                                                  child: AnimatedContainer(
                                                    duration: const Duration(
                                                        milliseconds: 220),
                                                    width: barWidth,
                                                    decoration: BoxDecoration(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8),
                                                      gradient: entry.steps <= 0
                                                          ? const LinearGradient(
                                                              colors: [
                                                                Color(
                                                                    0xFFCBD5E1),
                                                                Color(
                                                                    0xFFCBD5E1),
                                                              ],
                                                            )
                                                          : LinearGradient(
                                                              begin: Alignment
                                                                  .topCenter,
                                                              end: Alignment
                                                                  .bottomCenter,
                                                              colors: isSelected ||
                                                                      hitGoal
                                                                  ? const [
                                                                      Color(
                                                                          0xFF34D399),
                                                                      Color(
                                                                          0xFF10B981),
                                                                      Color(
                                                                          0xFF059669),
                                                                    ]
                                                                  : const [
                                                                      Color(
                                                                          0xFF99F6E4),
                                                                      Color(
                                                                          0xFF5EEAD4),
                                                                      Color(
                                                                          0xFF14B8A6),
                                                                    ],
                                                            ),
                                                      boxShadow: entry.steps <=
                                                              0
                                                          ? null
                                                          : [
                                                              BoxShadow(
                                                                color: (isSelected ||
                                                                            hitGoal
                                                                        ? const Color(
                                                                            0xFF059669)
                                                                        : const Color(
                                                                            0xFF0D9488))
                                                                    .withOpacity(
                                                                        isSelected
                                                                            ? 0.28
                                                                            : 0.14),
                                                                blurRadius:
                                                                    isSelected
                                                                        ? 8
                                                                        : 4,
                                                                offset:
                                                                    const Offset(
                                                                        0, 3),
                                                              ),
                                                            ],
                                                    ),
                                                    child: entry.steps <= 0
                                                        ? null
                                                        : ClipRRect(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        8),
                                                            child: Align(
                                                              alignment:
                                                                  Alignment
                                                                      .topCenter,
                                                              child: Container(
                                                                height: 4,
                                                                decoration:
                                                                    BoxDecoration(
                                                                  gradient:
                                                                      LinearGradient(
                                                                    begin: Alignment
                                                                        .topCenter,
                                                                    end: Alignment
                                                                        .bottomCenter,
                                                                    colors: [
                                                                      Colors
                                                                          .white
                                                                          .withOpacity(0.42),
                                                                      Colors
                                                                          .white
                                                                          .withOpacity(0.0),
                                                                    ],
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? const Color(0xFFE6F7EE)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        label,
                                        style: TextStyle(
                                          color: isSelected
                                              ? _emeraldDark
                                              : isToday
                                                  ? _textPrimary
                                                  : _mutedText,
                                          fontSize: 10.5,
                                          fontWeight: isSelected || isToday
                                              ? FontWeight.w700
                                              : FontWeight.w600,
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
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Bottom 3-Metric Summary Strip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _cardBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _WeeklyStatCell(
                      label: 'Weekly Total',
                      value: _formatNumber(totalSteps),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 24,
                    color: _cardBorder,
                  ),
                  Expanded(
                    child: _WeeklyStatCell(
                      label: 'Best ($bestDayLabel)',
                      value: _formatNumber(bestEntry.steps),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 24,
                    color: _cardBorder,
                  ),
                  Expanded(
                    child: _WeeklyStatCell(
                      label: 'Goals Hit',
                      value: '$goalsHit / 7',
                      highlight: goalsHit > 0,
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
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.95)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withOpacity(0.06),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F7EE),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.monitor_weight_rounded,
                    color: _tealAccent, size: 22),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Add your height, weight & age to unlock BMI and personalized step goals',
                  style: TextStyle(
                    color: _textSecondary,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: _mutedText, size: 20),
            ],
          ),
        ),
      );
    }

    final bmiValue =
        ProfileHealthInsights.bmi(profile.currentWeightKg, profile.heightCm);
    final category = AdultBmiCategory.fromValue(bmiValue);

    final double goalWeightKg = profile.targetWeightKg > 0
        ? profile.targetWeightKg
        : ProfileHealthInsights.recommendedTargetWeightKg(
            profile.currentWeightKg,
            profile.heightCm,
          );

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

    final categoryLabel = switch (category) {
      AdultBmiCategory.underweight => 'Underweight',
      AdultBmiCategory.normal => 'Healthy',
      AdultBmiCategory.overweight => 'Overweight',
      AdultBmiCategory.obesityI ||
      AdultBmiCategory.obesityII ||
      AdultBmiCategory.obesityIII =>
        'Obese',
    };
    final categoryColor = switch (category) {
      AdultBmiCategory.underweight => _tealAccent,
      AdultBmiCategory.normal => _emeraldDark,
      AdultBmiCategory.overweight => _amberAccent,
      AdultBmiCategory.obesityI ||
      AdultBmiCategory.obesityII ||
      AdultBmiCategory.obesityIII =>
        const Color(0xFFEF4444),
    };

    return _BouncyTapCard(
      onTap: () => context.push('/profile/bmi'),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        decoration: BoxDecoration(
          color: _cardSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.95)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withOpacity(0.06),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFF6FAF4), Color(0xFFEAF3EC)],
                ),
                border: Border.all(color: const Color(0xFFDDEBE0)),
              ),
              child: Center(
                child: CustomPaint(
                  size: const Size(48, 38),
                  painter: _MeasuringTapePainter(),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your Weight Goal',
                    style: TextStyle(
                      color: _textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        profile.currentWeightKg.toStringAsFixed(
                            profile.currentWeightKg % 1 == 0 ? 0 : 1),
                        style: const TextStyle(
                          color: _textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const Text(
                        ' kg',
                        style: TextStyle(
                          color: _mutedText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 7),
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: Color(0xFFE8F6EC),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          color: _emeraldDark,
                          size: 12,
                        ),
                      ),
                      Text(
                        goalWeightKg.toStringAsFixed(
                            goalWeightKg % 1 == 0 ? 0 : 1),
                        style: const TextStyle(
                          color: _emeraldDark,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const Text(
                        ' kg',
                        style: TextStyle(
                          color: _emeraldDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  // Mini goal progress track
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: SizedBox(
                      height: 4,
                      child: Stack(
                        children: [
                          Container(color: const Color(0xFFE8EDF3)),
                          FractionallySizedBox(
                            widthFactor: isAtTarget
                                ? 1.0
                                : (1.0 - (weightDiffKg / 15.0))
                                    .clamp(0.18, 0.92),
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFF34D399),
                                    Color(0xFF059669),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time_rounded,
                        color: _mutedText,
                        size: 13,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          isAtTarget
                              ? 'Target weight achieved!'
                              : '~ $daysNeeded days to goal',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _mutedText,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFECFDF5),
                    Color(0xFFDDF5E7),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFC5ECD6)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF059669).withOpacity(0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'BMI',
                    style: TextStyle(
                      color: _textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    bmiValue.toStringAsFixed(1),
                    style: const TextStyle(
                      color: _textPrimary,
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      letterSpacing: -0.3,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    categoryLabel,
                    style: TextStyle(
                      color: categoryColor,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: _mutedText,
              size: 18,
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
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        children: [
          const Icon(Icons.directions_walk_rounded,
              color: Color(0xFFEF4444), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: _textPrimary, fontSize: 12),
            ),
          ),
          if (needsSettings)
            const TextButton(
              onPressed: openAppSettings,
              child: Text(
                'Settings',
                style: TextStyle(
                  color: _tealAccent,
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
                        color: const Color(0xFFCBD5E1),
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
                          color: _textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded,
                            color: _mutedText),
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
                        color: _emeraldDark,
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
                      activeTrackColor: _emeraldAccent,
                      inactiveTrackColor: const Color(0xFFE2E8F0),
                      thumbColor: _emeraldDark,
                      overlayColor: _emeraldAccent.withOpacity(0.18),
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
                                ? _emeraldAccent
                                : _cardElevated,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: active
                                  ? _emeraldDark
                                  : _cardBorder,
                            ),
                          ),
                          child: Text(
                            '${p ~/ 1000}k',
                            style: TextStyle(
                              color: active ? Colors.white : _textSecondary,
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
                        backgroundColor: _emeraldDark,
                        foregroundColor: Colors.white,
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
                            backgroundColor: _textPrimary,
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

// ─────────────────────────────────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────
// Subtle Teal Wave Decoration for Hero Step Card
// ─────────────────────────────────────────────────────────────────────────────
class _HeroCardWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final wave1 = Path()
      ..moveTo(w * 0.56, 0)
      ..quadraticBezierTo(w * 0.72, h * 0.45, w * 0.58, h)
      ..lineTo(w, h)
      ..lineTo(w, 0)
      ..close();

    canvas.drawPath(
      wave1,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            const Color(0xFF10B981).withOpacity(0.06),
            const Color(0xFF0D9488).withOpacity(0.02),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// Gradient Circular Step Ring Painter
// ─────────────────────────────────────────────────────────────────────────────
class _GradientRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color startColor;
  final Color endColor;
  final double strokeWidth;

  const _GradientRingPainter({
    required this.progress,
    required this.trackColor,
    required this.startColor,
    required this.endColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    final activePaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [startColor, endColor, startColor],
        stops: const [0.0, 0.7, 1.0],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, sweepAngle, false, activePaint);
  }

  @override
  bool shouldRepaint(covariant _GradientRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Realistic 3D Coiled Lime-Green Measuring Tape Illustration Painter
// ─────────────────────────────────────────────────────────────────────────────
class _MeasuringTapePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft realistic contact shadow under coiled tape
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.85),
        width: w * 0.84,
        height: h * 0.28,
      ),
      Paint()
        ..color = Colors.black.withOpacity(0.14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Outer & inner coiled spiral rings inside the roll
    canvas.drawOval(
      Rect.fromLTWH(w * 0.10, h * 0.14, w * 0.80, h * 0.48),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7FA932), Color(0xFFA3D24D)],
        ).createShader(Rect.fromLTWH(0, 0, w, h))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.5,
    );

    canvas.drawOval(
      Rect.fromLTWH(w * 0.20, h * 0.21, w * 0.60, h * 0.34),
      Paint()
        ..color = const Color(0xFF8BB839).withOpacity(0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0,
    );

    // Subtle inner rim highlight on back wall
    canvas.drawOval(
      Rect.fromLTWH(w * 0.12, h * 0.15, w * 0.76, h * 0.44),
      Paint()
        ..color = Colors.white.withOpacity(0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Outer front 3D cylindrical ribbon of measuring tape
    final frontPath = Path()
      ..moveTo(w * 0.06, h * 0.40)
      ..quadraticBezierTo(w * 0.06, h * 0.72, w * 0.50, h * 0.74)
      ..quadraticBezierTo(w * 0.94, h * 0.72, w * 0.94, h * 0.40)
      ..lineTo(w * 0.94, h * 0.63)
      ..quadraticBezierTo(w * 0.94, h * 0.91, w * 0.50, h * 0.93)
      ..quadraticBezierTo(w * 0.06, h * 0.91, w * 0.06, h * 0.63)
      ..close();

    canvas.drawPath(
      frontPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF9AC943),
            Color(0xFFD5F191),
            Color(0xFFBDE868),
            Color(0xFF89B735),
          ],
          stops: [0.0, 0.35, 0.68, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Top specular edge highlight along the front ribbon
    final topEdge = Path()
      ..moveTo(w * 0.07, h * 0.42)
      ..quadraticBezierTo(w * 0.07, h * 0.72, w * 0.50, h * 0.74)
      ..quadraticBezierTo(w * 0.93, h * 0.72, w * 0.93, h * 0.42);
    canvas.drawPath(
      topEdge,
      Paint()
        ..color = Colors.white.withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // Metallic silver end-clasp on right tip
    final claspRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.89, h * 0.43, w * 0.06, h * 0.21),
      const Radius.circular(1.5),
    );
    canvas.drawRRect(
      claspRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE2E8F0), Color(0xFF94A3B8)],
        ).createShader(claspRect.outerRect),
    );

    // Crisp centimeter & millimeter tick marks along the front ribbon
    final tickPaint = Paint()
      ..color = const Color(0xFF365314).withOpacity(0.72)
      ..strokeWidth = 1.05
      ..strokeCap = StrokeCap.round;

    for (var i = 1; i <= 11; i++) {
      final t = i / 12.0;
      final x = w * (0.11 + t * 0.75);
      final curveOffset = math.sin(t * math.pi) * (h * 0.14);
      final yTop = h * 0.62 + curveOffset;
      final tickLen = (i % 2 == 0) ? 6.0 : 3.5;
      canvas.drawLine(
        Offset(x, yTop),
        Offset(x, yTop + tickLen),
        tickPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// Sneaker Icon Painter for Hero Step Ring
// ─────────────────────────────────────────────────────────────────────────────
class _SneakerIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shoePath = Path()
      ..moveTo(w * 0.10, h * 0.72)
      ..lineTo(w * 0.14, h * 0.34)
      ..quadraticBezierTo(w * 0.28, h * 0.42, w * 0.42, h * 0.20)
      ..lineTo(w * 0.56, h * 0.38)
      ..quadraticBezierTo(w * 0.78, h * 0.45, w * 0.92, h * 0.60)
      ..quadraticBezierTo(w * 0.96, h * 0.72, w * 0.88, h * 0.78)
      ..lineTo(w * 0.12, h * 0.78)
      ..close();

    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_cyanAccent, _emeraldAccent],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    canvas.drawPath(shoePath, paint);

    // Subtle sole line
    canvas.drawLine(
      Offset(w * 0.10, h * 0.88),
      Offset(w * 0.90, h * 0.88),
      Paint()
        ..color = _cyanAccent.withOpacity(0.85)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WeeklyStatCell extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _WeeklyStatCell({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: highlight ? _emeraldDark : _textPrimary,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: _mutedText,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
