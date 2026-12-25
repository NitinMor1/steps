import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/home_ui.dart';
import '../../../../core/providers/activity_provider.dart';
import '../../../../core/providers/gamification_provider.dart';
import '../../../../core/providers/meal_checkin_provider.dart';
import '../../../../core/services/step_tracker_service.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';


class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  int _selectedPeriod = 0; // 0: 7 Days, 1: 30 Days

  @override
  Widget build(BuildContext context) {
    final stepState = ref.watch(stepTrackerProvider);
    final days = _selectedPeriod == 0 ? 7 : 30;
    final historyAsync = ref.watch(activityHistoryProvider(days));
    final history = historyAsync.valueOrNull ?? const <DailyActivityEntry>[];
    final mealState = ref.watch(mealCheckinProvider);
    final journeyAsync = ref.watch(virtualJourneyProvider);
    final journey = journeyAsync.valueOrNull;

    return Scaffold(
      backgroundColor: HomeUi.bgCanvas,
      body: HomeBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: HomeUi.emeraldDark,
            backgroundColor: HomeUi.cardSurface,
            onRefresh: () async {
              ref.invalidate(activityHistoryProvider(days));
              ref.invalidate(virtualJourneyProvider);
              await ref.read(mealCheckinProvider.notifier).reloadFromStorage();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Activity & Day Log',
                    style: TextStyle(
                      color: HomeUi.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Period Toggle (7 Days vs 30 Days)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: HomeUi.cardDecoration(radius: 16),
                    child: Row(
                      children: [
                        _PeriodTab(
                          label: '7 Days',
                          selected: _selectedPeriod == 0,
                          onTap: () => setState(() => _selectedPeriod = 0),
                        ),
                        _PeriodTab(
                          label: '30 Days',
                          selected: _selectedPeriod == 1,
                          onTap: () => setState(() => _selectedPeriod = 1),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Major Stats Summary Strip
                  if (historyAsync.isLoading && history.isEmpty)
                    const ActivityStatsGridShimmer()
                  else
                    _buildMajorStatsGrid(history),
                  const SizedBox(height: 16),

                  // Bar Chart Card
                  _buildChartCard(history, stepState.stepGoal),
                  const SizedBox(height: 20),

                  // Day-Wise Activity & Meal Log (tap any day -> DayDetailScreen)
                  _buildDailyLogSection(
                    history,
                    mealState,
                    stepState.stepGoal,
                    historyAsync.isLoading,
                  ),
                  const SizedBox(height: 20),

                  // Personal Records Section
                  _buildPersonalRecords(stepState, history),
                  const SizedBox(height: 20),

                  // Virtual Walking Journey
                  if (journey != null) _buildVirtualJourneyCard(journey),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMajorStatsGrid(List<DailyActivityEntry> history) {
    final numberFmt = NumberFormat('#,###');
    final totalSteps = history.fold<int>(0, (sum, e) => sum + e.steps);
    final avgSteps = history.isNotEmpty ? (totalSteps / history.length).round() : 0;
    final totalKm = history.fold<double>(0, (sum, e) => sum + e.distanceKm);
    final totalBurned =
        history.fold<double>(0, (sum, e) => sum + e.activeCalories);

    return Row(
      children: [
        Expanded(
          child: _SummaryMiniCard(
            label: 'TOTAL STEPS',
            value: numberFmt.format(totalSteps),
            sub: 'Avg ${numberFmt.format(avgSteps)}/day',
            accent: HomeUi.emeraldDark,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryMiniCard(
            label: 'BURNED',
            value: '${numberFmt.format(totalBurned.round())} kcal',
            sub: '${totalKm.toStringAsFixed(1)} km walked',
            accent: HomeUi.amberAccent,
          ),
        ),
      ],
    );
  }

  Widget _buildChartCard(List<DailyActivityEntry> history, int stepGoal) {
    final maxStepsInList = history.fold<int>(0, (m, e) => math.max(m, e.steps));
    final maxY = math.max(stepGoal.toDouble(), maxStepsInList * 1.15)
        .clamp(2000.0, 50000.0);
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final numberFmt = NumberFormat('#,###');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: HomeUi.cardDecoration(radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'DAILY STEP TREND',
                style: TextStyle(
                  color: HomeUi.mutedText,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              Text(
                'Goal ${numberFmt.format(stepGoal)}',
                style: const TextStyle(
                  color: HomeUi.emeraldDark,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 165,
            width: double.infinity,
            child: history.isEmpty
                ? const ActivityChartShimmer()
                : BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: maxY,
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          tooltipBgColor: HomeUi.textPrimary,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final idx = group.x.toInt();
                            if (idx < 0 || idx >= history.length) return null;
                            final entry = history[idx];
                            return BarTooltipItem(
                              '${entry.date}\n${numberFmt.format(entry.steps)} steps',
                              const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 26,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (idx < 0 || idx >= history.length) {
                                return const Text('');
                              }
                              if (_selectedPeriod == 1 &&
                                  idx % 5 != 0 &&
                                  idx != history.length - 1) {
                                return const Text('');
                              }
                              final dt = DateTime.tryParse(history[idx].date);
                              if (dt == null) return const Text('');
                              final label = _selectedPeriod == 0
                                  ? DateFormat('E').format(dt)
                                  : DateFormat('d/M').format(dt);
                              final isToday = history[idx].date == todayStr;
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    color: isToday
                                        ? HomeUi.emeraldDark
                                        : HomeUi.mutedText,
                                    fontSize: 10,
                                    fontWeight: isToday
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: maxY / 4,
                        getDrawingHorizontalLine: (value) => const FlLine(
                          color: HomeUi.cardBorder,
                          strokeWidth: 1,
                          dashArray: [4, 4],
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: List.generate(history.length, (i) {
                        final entry = history[i];
                        final isToday = entry.date == todayStr;
                        return BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: entry.steps.toDouble(),
                              color: isToday
                                  ? HomeUi.emeraldDark
                                  : HomeUi.emeraldAccent.withOpacity(0.32),
                              width: _selectedPeriod == 0 ? 18 : 6,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyLogSection(
    List<DailyActivityEntry> history,
    MealCheckinState mealState,
    int stepGoal,
    bool isLoading,
  ) {
    final reversed = history.reversed.toList();
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final yesterdayStr = DateFormat('yyyy-MM-dd')
        .format(DateTime.now().subtract(const Duration(days: 1)));
    final numberFmt = NumberFormat('#,###');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'DAY-WISE LOG',
              style: TextStyle(
                color: HomeUi.mutedText,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              '• Tap any day for full details',
              style: TextStyle(color: HomeUi.textSecondary, fontSize: 11),
            ),
            const Spacer(),
            if (isLoading)
              const AppShimmer(
                child: ShimmerBox(width: 44, height: 12, radius: 6),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          decoration: HomeUi.cardDecoration(radius: 20),
          child: reversed.isEmpty
              ? (isLoading
                  ? const ActivityDailyLogShimmer()
                  : const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: Text(
                          'Start walking or log a meal to build your daily history',
                          style: TextStyle(color: HomeUi.mutedText, fontSize: 13),
                        ),
                      ),
                    ))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: reversed.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: HomeUi.cardBorder),
                  itemBuilder: (context, index) {
                    final item = reversed[index];
                    final dt = DateTime.tryParse(item.date);
                    final dateLabel = item.date == todayStr
                        ? 'Today'
                        : (item.date == yesterdayStr
                            ? 'Yesterday'
                            : (dt != null
                                ? DateFormat('EEE, MMM d').format(dt)
                                : item.date));
                    final progress = stepGoal > 0
                        ? (item.steps / stepGoal).clamp(0.0, 1.0)
                        : 0.0;
                    final goalMet = item.steps >= stepGoal;
                    final mealCount = mealState.loggedCountForDate(item.date);
                    final eatenKcal = mealState.eatenCaloriesForDate(item.date);

                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        context.push('/activity/day/${item.date}');
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 13),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  dateLabel,
                                  style: TextStyle(
                                    color: item.date == todayStr
                                        ? HomeUi.emeraldDark
                                        : HomeUi.textPrimary,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (goalMet) ...[
                                  const SizedBox(width: 6),
                                  const Icon(Icons.check_circle_rounded,
                                      color: HomeUi.emeraldDark, size: 15),
                                ],
                                const Spacer(),
                                Text(
                                  '${numberFmt.format(item.steps)} steps',
                                  style: const TextStyle(
                                    color: HomeUi.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.chevron_right_rounded,
                                    color: HomeUi.mutedText, size: 18),
                              ],
                            ),
                            const SizedBox(height: 7),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 5,
                                backgroundColor: HomeUi.cardElevated,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  goalMet
                                      ? HomeUi.emeraldDark
                                      : HomeUi.skyAccent,
                                ),
                              ),
                            ),
                            const SizedBox(height: 7),
                            Row(
                              children: [
                                Text(
                                  '${item.distanceKm.toStringAsFixed(2)} km • Burned ${item.activeCalories.round()} kcal',
                                  style: const TextStyle(
                                      color: HomeUi.mutedText, fontSize: 11.5),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: HomeUi.subtleCardDecoration(
                                    radius: 8,
                                    color: mealCount > 0
                                        ? HomeUi.amberAccent.withOpacity(0.12)
                                        : HomeUi.cardElevated,
                                    borderColor: mealCount > 0
                                        ? HomeUi.amberAccent.withOpacity(0.25)
                                        : HomeUi.cardBorder,
                                  ),
                                  child: Text(
                                    mealCount > 0
                                        ? 'Meals $mealCount/4 • $eatenKcal kcal'
                                        : 'No meals logged',
                                    style: TextStyle(
                                      color: mealCount > 0
                                          ? HomeUi.amberAccent
                                          : HomeUi.mutedText,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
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
        ),
      ],
    );
  }

  Widget _buildPersonalRecords(
      StepTrackingState stepState, List<DailyActivityEntry> history) {
    final numberFmt = NumberFormat('#,###');
    int bestSteps = stepState.todaySteps;
    double bestDistanceKm = stepState.distanceKm;
    double bestCalories = stepState.activeCalories;
    int streakDays = 0;

    for (final e in history) {
      if (e.steps > bestSteps) bestSteps = e.steps;
      if (e.distanceKm > bestDistanceKm) bestDistanceKm = e.distanceKm;
      if (e.activeCalories > bestCalories) bestCalories = e.activeCalories;
    }

    for (int i = history.length - 1; i >= 0; i--) {
      if (history[i].steps > 0) {
        streakDays++;
      } else if (i < history.length - 1) {
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PERSONAL RECORDS',
          style: TextStyle(
            color: HomeUi.mutedText,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildRecordCard(
                Icons.emoji_events_rounded,
                HomeUi.amberAccent,
                numberFmt.format(bestSteps),
                'steps',
                'Best Day Record',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildRecordCard(
                Icons.local_fire_department_rounded,
                HomeUi.coralAccent,
                '$streakDays days',
                '',
                'Active Streak',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildRecordCard(
                Icons.straighten_rounded,
                HomeUi.skyAccent,
                bestDistanceKm.toStringAsFixed(1),
                'km',
                'Furthest Distance',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildRecordCard(
                Icons.speed_rounded,
                HomeUi.emeraldDark,
                numberFmt.format(bestCalories.round()),
                'kcal',
                'Max Burned',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecordCard(
      IconData icon, Color color, String value, String unit, String title) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: HomeUi.cardDecoration(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(value,
                  style: const TextStyle(
                      color: HomeUi.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 3),
                Text(unit,
                    style:
                        const TextStyle(color: HomeUi.mutedText, fontSize: 11)),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(title,
              style: const TextStyle(color: HomeUi.mutedText, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildVirtualJourneyCard(dynamic journey) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: HomeUi.cardDecoration(radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.explore_rounded,
                      color: HomeUi.emeraldDark, size: 20),
                  SizedBox(width: 8),
                  Text('Virtual Walking Journey',
                      style: TextStyle(
                          color: HomeUi.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: HomeUi.subtleCardDecoration(
                  radius: 8,
                  color: HomeUi.mintBg,
                  borderColor: HomeUi.emeraldAccent.withOpacity(0.3),
                ),
                child: Text('${journey.progressPercent}%',
                    style: const TextStyle(
                        color: HomeUi.emeraldDark,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(journey.journeyName,
              style: const TextStyle(color: HomeUi.mutedText, fontSize: 12)),
          const SizedBox(height: 14),
          ...journey.checkpoints.map<Widget>((cp) {
            final isReached = cp.reached;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Icon(
                    isReached
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: isReached ? HomeUi.emeraldDark : HomeUi.mutedText,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      cp.name,
                      style: TextStyle(
                        color:
                            isReached ? HomeUi.textPrimary : HomeUi.mutedText,
                        fontSize: 13,
                        fontWeight:
                            isReached ? FontWeight.w700 : FontWeight.normal,
                      ),
                    ),
                  ),
                  Text(
                    '${cp.distanceKm.toInt()} km',
                    style: TextStyle(
                        color:
                            isReached ? HomeUi.emeraldDark : HomeUi.mutedText,
                        fontSize: 11),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}

class _PeriodTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? HomeUi.emeraldDark : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : HomeUi.textSecondary,
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryMiniCard extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final Color accent;

  const _SummaryMiniCard({
    required this.label,
    required this.value,
    required this.sub,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: HomeUi.cardDecoration(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: HomeUi.mutedText,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(sub,
              style: const TextStyle(color: HomeUi.textSecondary, fontSize: 11)),
        ],
      ),
    );
  }
}
