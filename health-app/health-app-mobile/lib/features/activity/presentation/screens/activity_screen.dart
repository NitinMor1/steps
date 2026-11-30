import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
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
      body: SingleChildScrollView(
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
            _buildChartCard(),
            const SizedBox(height: 20),

            // Personal Records Section
            _buildPersonalRecords(stepState),
            const SizedBox(height: 20),

            // Virtual Walking Journey Across India
            if (journey != null) _buildVirtualJourneyCard(journey),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard() {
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
            children: const [
              Text('Daily Step Distribution', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
              Text('Avg: 8,720 steps', style: TextStyle(color: Color(0xFF00E676), fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            width: double.infinity,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 14000,
                barTouchData: BarTouchData(enabled: true),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                        final idx = value.toInt();
                        if (idx >= 0 && idx < days.length) {
                          return Text(days[idx], style: const TextStyle(color: Color(0xFF7A8B99), fontSize: 11));
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: [
                  _makeBar(0, 7200, false),
                  _makeBar(1, 9400, false),
                  _makeBar(2, 6800, false),
                  _makeBar(3, 11200, false),
                  _makeBar(4, 8450, true), // Today
                  _makeBar(5, 10500, false),
                  _makeBar(6, 7500, false),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  BarChartGroupData _makeBar(int x, double y, bool isToday) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: isToday ? const Color(0xFF00E676) : const Color(0xFF1E2E38),
          width: 18,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        ),
      ],
    );
  }

  Widget _buildPersonalRecords(StepTrackingState stepState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Personal Records', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildRecordCard(Icons.emoji_events_rounded, const Color(0xFFFFD700), '18,450', 'steps', 'Best Day Record')),
            const SizedBox(width: 12),
            Expanded(child: _buildRecordCard(Icons.local_fire_department_rounded, const Color(0xFFFF5252), '14 days', '', 'Longest Streak')),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildRecordCard(Icons.straighten_rounded, const Color(0xFF00B0FF), '12.8', 'km', 'Furthest Distance')),
            const SizedBox(width: 12),
            Expanded(child: _buildRecordCard(Icons.speed_rounded, const Color(0xFF00E676), '840', 'kcal', 'Max Calories Burned')),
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
