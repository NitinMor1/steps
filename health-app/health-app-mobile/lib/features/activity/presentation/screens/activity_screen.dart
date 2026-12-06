import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../../core/providers/activity_provider.dart';
import '../../../../core/providers/gamification_provider.dart';
import '../../../../core/services/step_tracker_service.dart';

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  int _selectedPeriod = 0; // 0: Week, 1: Month

  @override
  Widget build(BuildContext context) {
    final stepState = ref.watch(stepTrackerProvider);
    final days = _selectedPeriod == 0 ? 7 : 30;
    final historyAsync = ref.watch(activityHistoryProvider(days));
    final history = historyAsync.valueOrNull ?? const <DailyActivityEntry>[];
    final journeyAsync = ref.watch(virtualJourneyProvider);
    final journey = journeyAsync.valueOrNull;

    return Scaffold(
      backgroundColor: const Color(0xFF070B0E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF070B0E),
        elevation: 0,
        title: const Text(
          'Activity & Journey',
          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
      body: RefreshIndicator(
        color: const Color(0xFF00E676),
        backgroundColor: const Color(0xFF101920),
        onRefresh: () async {
          ref.invalidate(activityHistoryProvider(days));
          ref.invalidate(virtualJourneyProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Period Toggle (Week vs Month)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFF141E24),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedPeriod = 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _selectedPeriod == 0 ? const Color(0xFF00E676) : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Weekly Trends',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _selectedPeriod == 0 ? Colors.black : Colors.white70,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedPeriod = 1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _selectedPeriod == 1 ? const Color(0xFF00E676) : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Monthly History',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _selectedPeriod == 1 ? Colors.black : Colors.white70,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Bar Chart Card
              _buildChartCard(history, stepState.stepGoal),
              const SizedBox(height: 20),

              // Daily Activity Log (shows exact steps per day)
              _buildDailyLogSection(history, stepState.stepGoal, historyAsync.isLoading),
              const SizedBox(height: 20),

              // Personal Records Section
              _buildPersonalRecords(stepState, history),
              const SizedBox(height: 20),

              // Virtual Walking Journey Across India
              if (journey != null) _buildVirtualJourneyCard(journey),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChartCard(List<DailyActivityEntry> history, int stepGoal) {
    final totalSteps = history.fold<int>(0, (sum, e) => sum + e.steps);
    final avgSteps = history.isNotEmpty ? (totalSteps / history.length).round() : 0;
    final maxStepsInList = history.fold<int>(0, (m, e) => math.max(m, e.steps));
    final maxY = math.max(stepGoal.toDouble(), maxStepsInList * 1.15).clamp(2000.0, 50000.0);
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final numberFmt = NumberFormat('#,###');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF101920),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Daily Step Distribution', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
              Text('Avg: ${numberFmt.format(avgSteps)} steps', style: const TextStyle(color: Color(0xFF00E676), fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            width: double.infinity,
            child: history.isEmpty
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)))
                : BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: maxY,
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final idx = group.x.toInt();
                            if (idx < 0 || idx >= history.length) return null;
                            final entry = history[idx];
                            return BarTooltipItem(
                              '${entry.date}\n${numberFmt.format(entry.steps)} steps',
                              const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (idx < 0 || idx >= history.length) return const Text('');
                              if (_selectedPeriod == 1 && idx % 5 != 0 && idx != history.length - 1) {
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
                                    color: isToday ? const Color(0xFF00E676) : const Color(0xFF7A8B99),
                                    fontSize: 10,
                                    fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      barGroups: List.generate(history.length, (i) {
                        final entry = history[i];
                        final isToday = entry.date == todayStr;
                        return _makeBar(i, entry.steps.toDouble(), isToday, width: _selectedPeriod == 0 ? 18 : 6);
                      }),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  BarChartGroupData _makeBar(int x, double y, bool isToday, {double width = 18}) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: isToday ? const Color(0xFF00E676) : const Color(0xFF1E2E38),
          width: width,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        ),
      ],
    );
  }

  Widget _buildDailyLogSection(List<DailyActivityEntry> history, int stepGoal, bool isLoading) {
    final reversed = history.reversed.toList();
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final yesterdayStr = DateFormat('yyyy-MM-dd').format(DateTime.now().subtract(const Duration(days: 1)));
    final numberFmt = NumberFormat('#,###');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Daily Steps History', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            if (isLoading)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF00E676)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF101920),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withOpacity(0.06)),
          ),
          child: reversed.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: Text('Start walking to build your daily history', style: TextStyle(color: Colors.white54, fontSize: 13)),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: reversed.length,
                  separatorBuilder: (_, __) => Divider(height: 1, color: Colors.white.withOpacity(0.06)),
                  itemBuilder: (context, index) {
                    final item = reversed[index];
                    final dt = DateTime.tryParse(item.date);
                    final dateLabel = item.date == todayStr
                        ? 'Today'
                        : (item.date == yesterdayStr
                            ? 'Yesterday'
                            : (dt != null ? DateFormat('EEE, MMM d').format(dt) : item.date));
                    final progress = stepGoal > 0 ? (item.steps / stepGoal).clamp(0.0, 1.0) : 0.0;
                    final goalMet = item.steps >= stepGoal;

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    dateLabel,
                                    style: TextStyle(
                                      color: item.date == todayStr ? const Color(0xFF00E676) : Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (goalMet) ...[
                                    const SizedBox(width: 6),
                                    const Icon(Icons.check_circle_rounded, color: Color(0xFF00E676), size: 15),
                                  ],
                                ],
                              ),
                              Text(
                                '${numberFmt.format(item.steps)} steps',
                                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 5,
                              backgroundColor: const Color(0xFF1E2E38),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                goalMet ? const Color(0xFF00E676) : const Color(0xFF00B0FF),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${item.distanceKm.toStringAsFixed(2)} km • ${item.activeCalories.toStringAsFixed(0)} kcal • ${item.activeMinutes} min',
                            style: const TextStyle(color: Color(0xFF7A8B99), fontSize: 11),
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

  Widget _buildPersonalRecords(StepTrackingState stepState, List<DailyActivityEntry> history) {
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

    // Active consecutive days with >0 steps ending today or yesterday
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
        const Text('Personal Records', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildRecordCard(Icons.emoji_events_rounded, const Color(0xFFFFD700), numberFmt.format(bestSteps), 'steps', 'Best Day Record')),
            const SizedBox(width: 12),
            Expanded(child: _buildRecordCard(Icons.local_fire_department_rounded, const Color(0xFFFF5252), '$streakDays days', '', 'Active Streak')),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildRecordCard(Icons.straighten_rounded, const Color(0xFF00B0FF), bestDistanceKm.toStringAsFixed(1), 'km', 'Furthest Distance')),
            const SizedBox(width: 12),
            Expanded(child: _buildRecordCard(Icons.speed_rounded, const Color(0xFF00E676), numberFmt.format(bestCalories.round()), 'kcal', 'Max Calories Burned')),
          ],
        ),
      ],
    );
  }

  Widget _buildRecordCard(IconData icon, Color color, String value, String unit, String title) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF101920),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 3),
                Text(unit, style: const TextStyle(color: Colors.white54, fontSize: 11)),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(title, style: const TextStyle(color: Color(0xFF7A8B99), fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildVirtualJourneyCard(dynamic journey) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF101920),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.explore_rounded, color: Color(0xFF00E676), size: 22),
                  SizedBox(width: 8),
                  Text('Virtual Walking Journey', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF00E676).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('${journey.progressPercent}%', style: const TextStyle(color: Color(0xFF00E676), fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(journey.journeyName, style: const TextStyle(color: Color(0xFF7A8B99), fontSize: 12)),
          const SizedBox(height: 14),

          // Journey checkpoints vertical milestone list
          ...journey.checkpoints.map<Widget>((cp) {
            final isReached = cp.reached;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Icon(
                    isReached ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    color: isReached ? const Color(0xFF00E676) : const Color(0xFF7A8B99),
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      cp.name,
                      style: TextStyle(
                        color: isReached ? Colors.white : Colors.white38,
                        fontSize: 13,
                        fontWeight: isReached ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                  Text(
                    '${cp.distanceKm.toInt()} km',
                    style: TextStyle(color: isReached ? const Color(0xFF00E676) : Colors.white38, fontSize: 11),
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
