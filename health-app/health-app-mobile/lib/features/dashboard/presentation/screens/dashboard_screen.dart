import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/step_tracker_service.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/social_provider.dart';
import '../../../../core/providers/gamification_provider.dart';
import '../../../../core/providers/activity_provider.dart';
import '../../../../core/providers/health_profile_provider.dart'
    show healthProfileProvider;
import '../../../../core/models/health_profile.dart';
import '../../../../core/services/health_calculator.dart';
import '../../../../core/services/profile_health_insights.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  late AnimationController _sweepController;
  late Animation<double> _sweepAnimation;

  // Local state for claimed quests in this session
  final Set<String> _claimedQuestIds = {};
  // Local state for cheered friends
  final Set<String> _cheeredFriendIds = {};

  @override
  void initState() {
    super.initState();

    // 1. Breathing pulse for ambient neon glow & hero ring
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // 2. Smooth continuous sweep for energy beams & shimmer highlights
    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3800),
    )..repeat();

    _sweepAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _sweepController, curve: Curves.linear),
    );
  }

  @override
  void dispose() {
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
    final goal = stepState.stepGoal > 0 ? stepState.stepGoal : 10000;

    return Scaffold(
      backgroundColor: const Color(0xFF181A20),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: const Color(0xFF9B6DFF),
          backgroundColor: const Color(0xFF242630),
          onRefresh: () async {
            ref.invalidate(activityHistoryProvider(7));
            ref.invalidate(healthProfileProvider);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 132),
            children: [
              _buildHomeHeader(context, user),
              if (stepState.error != null) ...[
                const SizedBox(height: 20),
                _buildStepTrackingNotice(stepState.error!),
              ],
              const SizedBox(height: 30),
              _buildHomeStepCard(
                  stepState.todaySteps, goal, stepState.progressPercent),
              const SizedBox(height: 26),
              const Text('Today\'s activity',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                      child: _buildHomeStat(
                          Icons.route_rounded,
                          'Distance',
                          stepState.distanceKm.toStringAsFixed(1),
                          'km',
                          const Color(0xFF58B7FF))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _buildHomeStat(
                          Icons.local_fire_department_rounded,
                          'Calories',
                          stepState.activeCalories.toInt().toString(),
                          'kcal',
                          const Color(0xFFFF9A67))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _buildHomeStat(
                          Icons.timer_outlined,
                          'Active',
                          stepState.activeMinutes.toString(),
                          'min',
                          const Color(0xFFB892FF))),
                ],
              ),
              const SizedBox(height: 26),
              _buildWeeklyOverviewCard(
                  context, weeklyAsync, stepState.todaySteps, goal),
              const SizedBox(height: 18),
              _buildBmiTrackerCard(
                  context, profile, stepState.todaySteps, goal),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHomeHeader(BuildContext context, dynamic user) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => context.go('/profile'),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
                color: const Color(0xFF292B35),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.08))),
            child: const Icon(Icons.person_rounded,
                color: Color(0xFFB892FF), size: 25),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_getTimeGreeting(),
                  style:
                      const TextStyle(color: Color(0xFF9E9EAA), fontSize: 13)),
              const SizedBox(height: 3),
              Text(user?.name ?? 'Welcome back',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHomeStepCard(int steps, int goal, double progress) {
    final ratio = (progress / 100).clamp(0.0, 1.0);
    final remaining = (goal - steps).clamp(0, goal);
    String format(int value) => value.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (match) => '${match[1]},');

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [Color(0xFF30264A), Color(0xFF242630)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFF9B6DFF).withOpacity(0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                  child: Text('STEP COUNT',
                      style: TextStyle(
                          color: Color(0xFFC9B4FF),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2))),
              IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Edit daily goal',
                  onPressed: () => _showEditGoalBottomSheet(context, goal),
                  icon: const Icon(Icons.tune_rounded,
                      color: Colors.white70, size: 20)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                  child: Text(format(steps),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 48,
                          fontWeight: FontWeight.w700,
                          height: 1.05,
                          letterSpacing: -1.5))),
              const Padding(
                  padding: EdgeInsets.only(bottom: 7),
                  child: Text('steps',
                      style:
                          TextStyle(color: Color(0xFFB7B4C3), fontSize: 14))),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
                value: ratio,
                minHeight: 9,
                backgroundColor: Colors.white.withOpacity(0.10),
                valueColor: const AlwaysStoppedAnimation(Color(0xFFAA82FF))),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                  child: Text(
                      remaining == 0
                          ? 'Daily goal complete'
                          : '${format(remaining)} steps to your goal',
                      style: const TextStyle(
                          color: Color(0xFFE7E1F2),
                          fontSize: 13,
                          fontWeight: FontWeight.w500))),
              Text('${progress.toInt()}%',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 5),
          Text('Daily goal: ${format(goal)} steps',
              style: const TextStyle(color: Color(0xFFAAA5B8), fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildHomeStat(
      IconData icon, String label, String value, String unit, Color color) {
    return Container(
      constraints: const BoxConstraints(minHeight: 126),
      padding: const EdgeInsets.fromLTRB(12, 14, 10, 13),
      decoration: BoxDecoration(
          color: const Color(0xFF22242D),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.055))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 14),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('$label · $unit',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF9E9EAA), fontSize: 10.5)),
        ],
      ),
    );
  }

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
    final maxSteps = days.fold<int>(goal, (m, e) => e.steps > m ? e.steps : m);

    String format(int value) => value.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (match) => '${match[1]},');

    const weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return GestureDetector(
      onTap: () => context.go('/activity'),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF22242D),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.055)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'This week',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                Text(
                  'Avg ${format(avgSteps)}/day',
                  style: const TextStyle(
                    color: Color(0xFFB892FF),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF9E9EAA),
                  size: 18,
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 82,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(days.length, (i) {
                  final entry = days[i];
                  final isToday = i == days.length - 1;
                  final dt = DateTime.tryParse(entry.date);
                  final label = dt != null
                      ? weekdayLetters[(dt.weekday - 1) % 7]
                      : weekdayLetters[i];
                  final ratio = maxSteps > 0
                      ? (entry.steps / maxSteps).clamp(0.08, 1.0)
                      : 0.08;
                  final goalMet = entry.steps >= goal;

                  return Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: entry.steps == 0 ? 0.10 : ratio,
                              child: Container(
                                width: 14,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  color: isToday
                                      ? const Color(0xFFAA82FF)
                                      : goalMet
                                          ? const Color(0xFF9B6DFF)
                                              .withOpacity(0.75)
                                          : Colors.white.withOpacity(0.14),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          label,
                          style: TextStyle(
                            color: isToday
                                ? Colors.white
                                : const Color(0xFF9E9EAA),
                            fontSize: 11,
                            fontWeight:
                                isToday ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${format(totalSteps)} total steps in the last 7 days',
              style: const TextStyle(
                color: Color(0xFF9E9EAA),
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBmiTrackerCard(
    BuildContext context,
    HealthProfile? profile,
    int todaySteps,
    int dailyGoal,
  ) {
    if (profile == null ||
        profile.heightCm <= 0 ||
        profile.currentWeightKg <= 0) {
      return GestureDetector(
        onTap: () => context.push('/profile/edit'),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF22242D),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.055)),
          ),
          child: const Row(
            children: [
              Icon(Icons.monitor_weight_rounded,
                  color: Color(0xFFB892FF), size: 22),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Add your height, weight & age to track BMI and step goals',
                  style: TextStyle(color: Color(0xFF9E9EAA), fontSize: 13),
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: Color(0xFF9E9EAA), size: 18),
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
      AdultBmiCategory.underweight => const Color(0xFF58B7FF),
      AdultBmiCategory.normal => const Color(0xFF00E5A3),
      AdultBmiCategory.overweight => const Color(0xFFFFB74D),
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

    // Determine target weight: use user's targetWeightKg if it moves toward healthy range,
    // otherwise use nearest healthy BMI boundary.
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

    // Personalized calories burned per step based on height, weight & gender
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

    String format(int value) => value.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (match) => '${match[1]},');

    return GestureDetector(
      onTap: () => context.push('/profile/bmi'),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF22242D),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.055)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.monitor_weight_rounded,
                      color: statusColor, size: 20),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'BMI & Goal Tracker',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${profile.age != null ? '${profile.age}y · ' : ''}$genderLabel · ${profile.shortFormattedHeight} · ${profile.currentWeightKg.toStringAsFixed(1)} kg',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF9E9EAA),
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
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  bmiValue.toStringAsFixed(1),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(width: 6),
                const Padding(
                  padding: EdgeInsets.only(bottom: 4),
                  child: Text(
                    'BMI',
                    style: TextStyle(
                      color: Color(0xFF9E9EAA),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'Ideal: 18.5–24.9 (${healthyRange.min.toStringAsFixed(0)}–${healthyRange.max.toStringAsFixed(0)} kg)',
                  style: const TextStyle(
                    color: Color(0xFF9E9EAA),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Visual 4-zone BMI Scale with live indicator
            LayoutBuilder(
              builder: (context, constraints) {
                final markerLeft =
                    (constraints.maxWidth - 12) * bmiPosition;
                return SizedBox(
                  height: 16,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 14,
                              child: Container(
                                  height: 7, color: const Color(0xFF58B7FF)),
                            ),
                            Expanded(
                              flex: 26,
                              child: Container(
                                  height: 7, color: const Color(0xFF00E5A3)),
                            ),
                            Expanded(
                              flex: 20,
                              child: Container(
                                  height: 7, color: const Color(0xFFFFB74D)),
                            ),
                            Expanded(
                              flex: 40,
                              child: Container(
                                  height: 7, color: const Color(0xFFFF6B6B)),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: markerLeft,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: const Color(0xFF22242D), width: 2),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1C24),
                borderRadius: BorderRadius.circular(14),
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
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: Color(0xFF9E9EAA), size: 16),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAtTarget
                        ? 'Keep walking ${format(dailyTarget)} steps/day to stay on track.'
                        : isUnderweight
                            ? 'Walk ${format(dailyTarget)} steps/day with a balanced calorie surplus.'
                            : 'Walk ~${format(totalStepsNeeded)} total steps (${format(dailyTarget)}/day) to reach goal.',
                    style: const TextStyle(
                      color: Color(0xFF9E9EAA),
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: paceRatio,
                      minHeight: 6,
                      backgroundColor: Colors.white.withOpacity(0.08),
                      valueColor: AlwaysStoppedAnimation(statusColor),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Today: ${format(todaySteps)} / ${format(dailyTarget)} steps',
                        style: const TextStyle(
                          color: Color(0xFFB7B4C3),
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        '${(paceRatio * 100).toInt()}%',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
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

  Widget _buildStepTrackingNotice(String message) {
    final needsSettings = message.toLowerCase().contains('permission');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF321F2B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF6B3547)),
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
            TextButton(
              onPressed: openAppSettings,
              child: const Text('Settings'),
            ),
        ],
      ),
    );
  }

  // ── Ambient Background Lighting (Dynamic Glow Orbs) ────────────────────────
  Widget _buildAmbientGlowBackground() {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, _) {
        final scale = _pulseAnimation.value;
        return IgnorePointer(
          child: Stack(
            children: [
              // Top-Right Emerald Aurora
              Positioned(
                top: -60,
                right: -60,
                child: Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 280,
                    height: 280,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF00F59B).withOpacity(0.12),
                          const Color(0xFF00E5FF).withOpacity(0.04),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Mid-Left Electric Cyan Pulse
              Positioned(
                top: 360,
                left: -80,
                child: Transform.scale(
                  scale: 2.0 - scale, // alternate breathing
                  child: Container(
                    width: 260,
                    height: 260,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF00E5FF).withOpacity(0.08),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Bottom Crimson Battle Energy
              Positioned(
                bottom: 80,
                right: -40,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFF3D71).withOpacity(0.06),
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

  // ── 1. Top Gamified Header Widget ──────────────────────────────────────────
  Widget _buildTopBar(
    BuildContext context,
    dynamic user,
    AsyncValue<dynamic> gamificationAsync,
  ) {
    final gameData = gamificationAsync.valueOrNull;
    final level = gameData?.level ?? 12;
    final coins = gameData?.coins ?? 480;
    final streak = gameData?.currentStreak ?? 7;
    final xpProgress = gameData?.xpProgress ?? 0.69;

    return Row(
      children: [
        // Concentric Level Ring & Avatar
        GestureDetector(
          onTap: () => context.go('/profile'),
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Outer XP Arc Glow
              SizedBox(
                width: 52,
                height: 52,
                child: CircularProgressIndicator(
                  value: xpProgress,
                  strokeWidth: 3.0,
                  strokeCap: StrokeCap.round,
                  backgroundColor: const Color(0xFF16222A),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF00F59B)),
                ),
              ),

              // Inner Avatar Core
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0xFF1E313D), Color(0xFF0E181F)],
                  ),
                ),
                child: const Icon(Icons.person,
                    color: Color(0xFF00F59B), size: 24),
              ),

              // Level Pill Badge
              Positioned(
                bottom: -4,
                right: -4,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFD700), Color(0xFFFF9100)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF9100).withOpacity(0.5),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    'L$level',
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),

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
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Streak Flame Capsule
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 2.5),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFFFF3D71).withOpacity(0.22),
                          const Color(0xFFFF9100).withOpacity(0.14),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFFF5252).withOpacity(0.4),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🔥', style: TextStyle(fontSize: 11)),
                        const SizedBox(width: 3),
                        Text(
                          '$streak',
                          style: const TextStyle(
                            color: Color(0xFFFF5252),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                gameData?.title ?? '10K Warrior • Squad MVP',
                style: const TextStyle(
                  color: Color(0xFF7A8B99),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),

        // 3D Gold Coin Wallet Chip
        GestureDetector(
          onTap: () => _showCoinShopDialog(context, coins),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF1B2830),
                  const Color(0xFF101920).withOpacity(0.9),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFFFD700).withOpacity(0.4),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFD700).withOpacity(0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.monetization_on,
                    color: Color(0xFFFFD700), size: 16),
                const SizedBox(width: 5),
                Text(
                  '$coins',
                  style: const TextStyle(
                    color: Color(0xFFFFEA79),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── 2. Time-Aware Aurora Health Briefing Card ───────────────────────────────
  Widget _buildDynamicBriefing(int steps, int cal, int goal) {
    final hour = DateTime.now().hour;
    String briefingTitle = 'Morning Briefing • 8:00 AM';
    String statusTag = 'Fresh Momentum';
    IconData icon = Icons.wb_sunny_rounded;
    Color iconColor = const Color(0xFFFFAB00);
    List<Color> gradColors = [
      const Color(0xFF00F59B).withOpacity(0.12),
      const Color(0xFF00E5FF).withOpacity(0.04),
    ];

    if (hour >= 12 && hour < 18) {
      briefingTitle = 'Mid-Day Movement Boost • 2:30 PM';
      statusTag = 'Peak Stride';
      icon = Icons.directions_run_rounded;
      iconColor = const Color(0xFF00E5FF);
      gradColors = [
        const Color(0xFF00E5FF).withOpacity(0.14),
        const Color(0xFF00F59B).withOpacity(0.04),
      ];
    } else if (hour >= 18) {
      briefingTitle = 'Evening Wrap-Up • 8:30 PM';
      statusTag = 'Daily Finish';
      icon = Icons.bedtime_rounded;
      iconColor = const Color(0xFFFF9100);
      gradColors = [
        const Color(0xFFFF9100).withOpacity(0.12),
        const Color(0xFF7928CA).withOpacity(0.06),
      ];
    }

    final remaining = (goal - steps).clamp(0, goal);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF00F59B).withOpacity(0.22),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Glowing Icon Badge
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.18),
              shape: BoxShape.circle,
              border: Border.all(color: iconColor.withOpacity(0.35), width: 1),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      briefingTitle,
                      style: const TextStyle(
                        color: Color(0xFF00F59B),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        statusTag,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  steps > 0
                      ? 'You\'ve crushed ${steps.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (m) => "${m[1]},")} steps ($cal kcal) today. Only $remaining steps away from your ${goal.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (m) => "${m[1]},")} target!'
                      : 'Today\'s mission is ${goal.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (m) => "${m[1]},")} steps. Lace up and make every single stride power up your squad!',
                  style: const TextStyle(
                    color: Color(0xFFD4E0ED),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 3. Flagship Hero Step Ring & Metric Glass Pods ──────────────────────────
  Widget _buildHeroStepCard(
    int steps,
    int goal,
    double progress,
    int calories,
    double distance,
    int activeMins,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: const Color(0xFF0F161C),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withOpacity(0.08), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00F59B).withOpacity(0.06),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Step Counter Animated Custom Ring
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, _) {
              final scale = _pulseAnimation.value;
              return Transform.scale(
                scale: scale,
                child: SizedBox(
                  width: 210,
                  height: 210,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Custom Neon Glow Ring Painter
                      CustomPaint(
                        size: const Size(210, 210),
                        painter: _NeonStepRingPainter(
                          progressRatio: (progress / 100).clamp(0.0, 1.0),
                          glowPulse: scale,
                        ),
                      ),

                      // Center Metrics Stack
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Glowing walking icon with soft shadow
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00F59B).withOpacity(0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.directions_walk_rounded,
                              color: Color(0xFF00F59B),
                              size: 24,
                            ),
                          ),
                          const SizedBox(height: 6),

                          // Rolling Step Counter Animation
                          TweenAnimationBuilder<int>(
                            tween: IntTween(begin: 0, end: steps),
                            duration: const Duration(milliseconds: 1000),
                            curve: Curves.easeOutCubic,
                            builder: (context, animatedValue, _) {
                              final formatted =
                                  animatedValue.toString().replaceAllMapped(
                                        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                                        (Match m) => '${m[1]},',
                                      );
                              return Text(
                                formatted,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 38,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -1.0,
                                  height: 1.1,
                                ),
                              );
                            },
                          ),

                          // Goal Pill with Edit Button
                          GestureDetector(
                            onTap: () =>
                                _showEditGoalBottomSheet(context, goal),
                            child: Container(
                              margin: const EdgeInsets.only(top: 4),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF16232B),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.08),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Goal: ${goal.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (m) => "${m[1]},")}',
                                    style: const TextStyle(
                                      color: Color(0xFF8B9BA8),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.edit_rounded,
                                      color: Color(0xFF00F59B), size: 12),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Achieved Percentage Pill
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 3.5),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFF00F59B).withOpacity(0.2),
                                  const Color(0xFF00E5FF).withOpacity(0.1),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color:
                                    const Color(0xFF00F59B).withOpacity(0.35),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              '${progress.toInt()}% achieved',
                              style: const TextStyle(
                                color: Color(0xFF00F59B),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),

          // ── Sub-metrics: 3 Individual Frosted Glass Pods ───────────────────
          Row(
            children: [
              // 1. Calories Pod
              Expanded(
                child: _buildMetricGlassPod(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: const Color(0xFFFF5252),
                  accentColor: const Color(0xFFFF5252),
                  value: '$calories',
                  unit: 'kcal',
                  label: 'Calories',
                  progressRatio: (calories / 500).clamp(0.0, 1.0),
                ),
              ),
              const SizedBox(width: 10),

              // 2. Distance Pod
              Expanded(
                child: _buildMetricGlassPod(
                  icon: Icons.straighten_rounded,
                  iconColor: const Color(0xFF00E5FF),
                  accentColor: const Color(0xFF00E5FF),
                  value: distance.toStringAsFixed(1),
                  unit: 'km',
                  label: 'Distance',
                  progressRatio: (distance / 8.0).clamp(0.0, 1.0),
                ),
              ),
              const SizedBox(width: 10),

              // 3. Active Time Pod
              Expanded(
                child: _buildMetricGlassPod(
                  icon: Icons.bolt_rounded,
                  iconColor: const Color(0xFFFFD700),
                  accentColor: const Color(0xFFFFD700),
                  value: '$activeMins',
                  unit: 'min',
                  label: 'Active',
                  progressRatio: (activeMins / 60.0).clamp(0.0, 1.0),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Individual Frosted Glass Metric Pod
  Widget _buildMetricGlassPod({
    required IconData icon,
    required Color iconColor,
    required Color accentColor,
    required String value,
    required String unit,
    required String label,
    required double progressRatio,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF131D24),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withOpacity(0.07),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon badge
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 16),
          ),
          const SizedBox(height: 8),

          // Value & Unit
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(width: 2),
              Text(
                unit,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.55),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),

          // Label
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF7A8B99),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),

          // Micro Progress Line
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: progressRatio,
              minHeight: 3.5,
              backgroundColor: const Color(0xFF1E2B34),
              valueColor: AlwaysStoppedAnimation(accentColor),
            ),
          ),
        ],
      ),
    );
  }

  // ── 4. Weekly Consistency Matrix (Mon–Sun) ──────────────────────────────────
  Widget _buildWeeklyStreakStrip(int todaySteps, int goal) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final currentDayIndex = DateTime.now().weekday - 1; // 0 for Mon, 6 for Sun

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F161C),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.07), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Text('🔥', style: TextStyle(fontSize: 16)),
                  SizedBox(width: 6),
                  Text(
                    'Weekly Consistency',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF5252).withOpacity(0.14),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: const Color(0xFFFF5252).withOpacity(0.35)),
                ),
                child: const Text(
                  '7-Day Streak Active',
                  style: TextStyle(
                    color: Color(0xFFFF5252),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Mon–Sun Pill Capsules
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final isPast = i < currentDayIndex;
              final isToday = i == currentDayIndex;
              final hitGoal = isPast || (isToday && todaySteps >= goal);

              return Column(
                children: [
                  Container(
                    width: 40,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isToday
                          ? const Color(0xFF00F59B).withOpacity(0.18)
                          : hitGoal
                              ? const Color(0xFF14241E)
                              : const Color(0xFF131D24),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isToday
                            ? const Color(0xFF00F59B)
                            : hitGoal
                                ? const Color(0xFF00F59B).withOpacity(0.35)
                                : Colors.white10,
                        width: isToday ? 2 : 1,
                      ),
                      boxShadow: isToday
                          ? [
                              BoxShadow(
                                color: const Color(0xFF00F59B).withOpacity(0.3),
                                blurRadius: 10,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: isToday
                          ? const Text('🔥', style: TextStyle(fontSize: 18))
                          : hitGoal
                              ? const Icon(Icons.check_rounded,
                                  color: Color(0xFF00F59B), size: 20)
                              : Text(
                                  days[i][0],
                                  style: const TextStyle(
                                    color: Colors.white38,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    days[i],
                    style: TextStyle(
                      color: isToday
                          ? const Color(0xFF00F59B)
                          : const Color(0xFF7A8B99),
                      fontSize: 11,
                      fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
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
  Widget _buildFriendsTicker(
      BuildContext context, AsyncValue<dynamic> friendsAsync) {
    final friends = friendsAsync.valueOrNull ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: const [
                Icon(Icons.groups_rounded, color: Color(0xFF00F59B), size: 18),
                SizedBox(width: 6),
                Text(
                  'Friends Activity',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            GestureDetector(
              onTap: () => context.go('/community'),
              child: const Text(
                'View Leaderboard →',
                style: TextStyle(
                  color: Color(0xFF00F59B),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 112,
          child: friends.isEmpty
              ? const Center(
                  child: Text('No friends active yet',
                      style: TextStyle(color: Colors.white54)))
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: friends.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final f = friends[i];
                    final isFirst = i == 0;
                    final isCheered = _cheeredFriendIds.contains(f.id);

                    return Container(
                      width: 160,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F161C),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isFirst
                              ? const Color(0xFFFFD700).withOpacity(0.4)
                              : Colors.white.withOpacity(0.07),
                          width: 1,
                        ),
                        boxShadow: isFirst
                            ? [
                                BoxShadow(
                                  color:
                                      const Color(0xFFFFD700).withOpacity(0.1),
                                  blurRadius: 10,
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  CircleAvatar(
                                    radius: 14,
                                    backgroundColor: const Color(0xFF1E2E38),
                                    child: Text(
                                      f.name.isNotEmpty ? f.name[0] : 'U',
                                      style: const TextStyle(
                                        color: Color(0xFF00F59B),
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  // Live radar pulsing dot
                                  Positioned(
                                    right: -1,
                                    bottom: -1,
                                    child: Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF00F59B),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: const Color(0xFF0F161C),
                                            width: 1),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  f.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isFirst)
                                const Text('👑',
                                    style: TextStyle(fontSize: 14)),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    f.todaySteps.toString().replaceAllMapped(
                                          RegExp(
                                              r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                                          (Match m) => '${m[1]},',
                                        ),
                                    style: const TextStyle(
                                      color: Color(0xFF00F59B),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const Text('steps',
                                      style: TextStyle(
                                          color: Colors.white38, fontSize: 10)),
                                ],
                              ),

                              // Interactive Cheer Button with Micro Bounce
                              GestureDetector(
                                onTap: () => _sendCheer(context, f.id, f.name),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4.5),
                                  decoration: BoxDecoration(
                                    color: isCheered
                                        ? const Color(0xFF00F59B)
                                            .withOpacity(0.2)
                                        : const Color(0xFF19252F),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isCheered
                                          ? const Color(0xFF00F59B)
                                          : Colors.white12,
                                    ),
                                  ),
                                  child: Text(
                                    isCheered ? '✓ Cheered' : '👏 Cheer',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isCheered
                                          ? const Color(0xFF00F59B)
                                          : Colors.white70,
                                      fontWeight: FontWeight.w600,
                                    ),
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
        ),
      ],
    );
  }

  void _sendCheer(BuildContext context, String friendId, String friendName) {
    setState(() {
      _cheeredFriendIds.add(friendId);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Text('🎉', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Sent High-Five to $friendName! (+5 Social XP)',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF14241E),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFF00F59B), width: 1),
        ),
      ),
    );
  }

  // ── 6. Daily Quests with Interactive Claim Button ─────────────────────────
  Widget _buildDailyQuests(
      BuildContext context, AsyncValue<dynamic> questsAsync) {
    final quests = questsAsync.valueOrNull ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: const [
                Icon(Icons.military_tech_rounded,
                    color: Color(0xFFFFD700), size: 18),
                SizedBox(width: 6),
                Text(
                  'Daily Missions',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            GestureDetector(
              onTap: () => context.go('/challenges'),
              child: const Text(
                'All Challenges →',
                style: TextStyle(
                  color: Color(0xFF00F59B),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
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
              color: const Color(0xFF0F161C),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isClaimed
                    ? Colors.white.withOpacity(0.04)
                    : isCompleted
                        ? const Color(0xFF00F59B).withOpacity(0.4)
                        : Colors.white.withOpacity(0.07),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                // Completed Check or Progress Circle
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? const Color(0xFF00F59B).withOpacity(0.18)
                        : const Color(0xFF1A2630),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: isCompleted
                        ? const Color(0xFF00F59B)
                        : const Color(0xFF7A8B99),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),

                // Quest Title & Description
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        q.title,
                        style: TextStyle(
                          color: isClaimed ? Colors.white54 : Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          decoration:
                              isClaimed ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        q.description,
                        style: const TextStyle(
                            color: Color(0xFF7A8B99), fontSize: 11.5),
                      ),
                    ],
                  ),
                ),

                // CLAIM Button or Reward Pill
                if (isCompleted && !isClaimed)
                  AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, _) {
                      return Transform.scale(
                        scale: _pulseAnimation.value,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00F59B),
                            foregroundColor: Colors.black,
                            minimumSize: const Size(72, 34),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 6,
                            shadowColor:
                                const Color(0xFF00F59B).withOpacity(0.5),
                          ),
                          onPressed: () => _claimQuest(context, q),
                          child: const Text(
                            'CLAIM',
                            style: TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w900),
                          ),
                        ),
                      );
                    },
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 4.5),
                    decoration: BoxDecoration(
                      color: isClaimed
                          ? Colors.white10
                          : const Color(0xFFFFD700).withOpacity(0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isClaimed
                            ? Colors.transparent
                            : const Color(0xFFFFD700).withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      isClaimed ? 'Claimed ✓' : '+${q.rewardXp} XP',
                      style: TextStyle(
                        color: isClaimed
                            ? Colors.white38
                            : const Color(0xFFFFD700),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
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
        backgroundColor: const Color(0xFF121B22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(
              color: const Color(0xFF00F59B).withOpacity(0.4), width: 1.5),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            const Text('🏆', style: TextStyle(fontSize: 52)),
            const SizedBox(height: 14),
            const Text(
              'Mission Accomplished!',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You crushed "${q.title}" and unlocked valuable rewards!',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF8B9BA8), fontSize: 13),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700).withOpacity(0.18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: const Color(0xFFFFD700).withOpacity(0.4)),
                  ),
                  child: Text(
                    '+${q.rewardXp} XP',
                    style: const TextStyle(
                      color: Color(0xFFFFD700),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00F59B).withOpacity(0.18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: const Color(0xFF00F59B).withOpacity(0.4)),
                  ),
                  child: Text(
                    '+${q.rewardCoins} 🪙 Coins',
                    style: const TextStyle(
                      color: Color(0xFF00F59B),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00F59B),
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 6,
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Collect & Continue',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── 7. Live Squad Clash (Team vs Team Arena) ───────────────────────────────
  Widget _buildBattleSnippet(
      BuildContext context, AsyncValue<dynamic> battleAsync) {
    final battle = battleAsync.valueOrNull;
    if (battle == null) return const SizedBox.shrink();

    final total = battle.teamA.weeklySteps + battle.teamB.weeklySteps;
    final double rawRatio =
        total > 0 ? (battle.teamA.weeklySteps / total) : 0.5;
    final int flexA = (rawRatio * 100).toInt().clamp(5, 95);
    final int flexB = 100 - flexA;

    return GestureDetector(
      onTap: () => context.go('/community'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF221128), Color(0xFF0D141C)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
              color: const Color(0xFFFF3D71).withOpacity(0.4), width: 1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF3D71).withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF3D71).withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.shield_rounded,
                          color: Color(0xFFFF3D71), size: 16),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Live Squad Clash Arena',
                      style: TextStyle(
                        color: Color(0xFFFF5252),
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${battle.endsInHours}h left in round',
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Team A
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      battle.teamA.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${battle.teamA.weeklySteps.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (m) => "${m[1]},")} steps',
                      style: const TextStyle(
                        color: Color(0xFF00F59B),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),

                // VS Badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF3D71).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: const Color(0xFFFF3D71).withOpacity(0.4)),
                  ),
                  child: const Text(
                    'VS',
                    style: TextStyle(
                      color: Color(0xFFFF3D71),
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                    ),
                  ),
                ),

                // Team B
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      battle.teamB.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${battle.teamB.weeklySteps.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (m) => "${m[1]},")} steps',
                      style: const TextStyle(
                        color: Color(0xFFFF9100),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Animated Tug-of-War Bar with Sweep
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: [
                    Expanded(
                      flex: flexA,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF00F59B), Color(0xFF00E5FF)],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: flexB,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFFFF9100), Color(0xFFFF3D71)],
                          ),
                        ),
                      ),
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

  // ── Quick Goal Editor Bottom Sheet ─────────────────────────────────────────
  void _showEditGoalBottomSheet(BuildContext context, int currentGoal) {
    double tempGoal = currentGoal.toDouble().clamp(4000.0, 20000.0);

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF101920),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Customize Daily Target',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.white54),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Set an ambitious target that builds habits and earns you trophies:',
                    style: TextStyle(color: Color(0xFF7A8B99), fontSize: 13),
                  ),
                  const SizedBox(height: 22),
                  Center(
                    child: Text(
                      '${tempGoal.toInt().toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (m) => "${m[1]},")} Steps / day',
                      style: const TextStyle(
                        color: Color(0xFF00F59B),
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Slider(
                    value: tempGoal,
                    min: 4000,
                    max: 20000,
                    divisions: 16,
                    activeColor: const Color(0xFF00F59B),
                    inactiveColor: const Color(0xFF1E2E38),
                    onChanged: (val) {
                      setSheetState(() => tempGoal = val);
                    },
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00F59B),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        ref
                            .read(stepTrackerProvider.notifier)
                            .setStepGoal(tempGoal.toInt());
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Target updated to ${tempGoal.toInt()} steps!',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            backgroundColor: const Color(0xFF14241E),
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

  // ── Coin Shop Preview Dialog ───────────────────────────────────────────────
  void _showCoinShopDialog(BuildContext context, int coins) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF121B22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(
              color: const Color(0xFFFFD700).withOpacity(0.3), width: 1.5),
        ),
        title: Row(
          children: [
            const Icon(Icons.monetization_on,
                color: Color(0xFFFFD700), size: 24),
            const SizedBox(width: 8),
            Text(
              '$coins Coins Available',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Earn coins by completing daily missions, walking streaks, and winning group battles.',
              style: TextStyle(color: Color(0xFF8B9BA8), fontSize: 13),
            ),
            SizedBox(height: 14),
            Text(
              'Use coins in your Profile to unlock:',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13),
            ),
            SizedBox(height: 6),
            Text(
              '• Cyber Runner skins\n• Neon profile auras\n• Legendary titles & accessories',
              style: TextStyle(
                  color: Color(0xFF00F59B), fontSize: 12.5, height: 1.4),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00F59B),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(context);
              context.go('/profile');
            },
            child: const Text('Visit Wardrobe',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Custom Neon Step Ring Painter with Multi-Pass Glow & Gradient Sweep
// ─────────────────────────────────────────────────────────────────────────────
class _NeonStepRingPainter extends CustomPainter {
  final double progressRatio; // 0.0 to 1.0
  final double glowPulse;

  const _NeonStepRingPainter({
    required this.progressRatio,
    required this.glowPulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 24) / 2;
    const strokeWidth = 14.0;
    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progressRatio;

    // 1. Dark Metallic Track
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = const Color(0xFF16232C);
    canvas.drawCircle(center, radius, trackPaint);

    if (progressRatio <= 0.001) return;

    // Gradient definition for progress
    const gradient = SweepGradient(
      startAngle: 0.0,
      endAngle: 2 * math.pi,
      colors: [
        Color(0xFF00F59B),
        Color(0xFF00E5FF),
        Color(0xFF76FF03),
        Color(0xFF00F59B),
      ],
      transform: GradientRotation(-math.pi / 2),
    );

    final rect = Rect.fromCircle(center: center, radius: radius);

    // 2. Ambient Neon Bloom (MaskFilter blur pass)
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 4.0
      ..strokeCap = StrokeCap.round
      ..shader = gradient.createShader(rect)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10 * glowPulse);

    canvas.drawArc(rect, startAngle, sweepAngle, false, glowPaint);

    // 3. Primary Crisp Neon Gradient Arc
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = gradient.createShader(rect);

    canvas.drawArc(rect, startAngle, sweepAngle, false, arcPaint);

    // 4. Glowing Head Cap Bead (Tip of the arc)
    final tipAngle = startAngle + sweepAngle;
    final tipCenter = Offset(
      center.dx + radius * math.cos(tipAngle),
      center.dy + radius * math.sin(tipAngle),
    );

    // Outer Halo Ring on Head
    final headHaloPaint = Paint()
      ..color = const Color(0xFF00F59B).withOpacity(0.5 * glowPulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(tipCenter, 7.0 * glowPulse, headHaloPaint);

    // Inner Hot-White Bead
    final headCenterPaint = Paint()..color = Colors.white;
    canvas.drawCircle(tipCenter, 4.0, headCenterPaint);
  }

  @override
  bool shouldRepaint(covariant _NeonStepRingPainter oldDelegate) {
    return oldDelegate.progressRatio != progressRatio ||
        oldDelegate.glowPulse != glowPulse;
  }
}
