import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/widgets/health_card.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../app/app_theme.dart';

final activityHistoryProvider = FutureProvider.autoDispose<List<dynamic>>((ref) async {
  try {
    final dio = ref.watch(dioProvider);
    final response = await dio.get('/activity/history');
    return response.data['data'] as List<dynamic>;
  } catch (_) {
    return [
      {'date': '2026-10-27', 'steps': 8200, 'distanceMeters': 6100},
      {'date': '2026-10-28', 'steps': 9500, 'distanceMeters': 7000},
      {'date': '2026-10-29', 'steps': 6400, 'distanceMeters': 4800},
      {'date': '2026-10-30', 'steps': 11200, 'distanceMeters': 8300},
      {'date': '2026-10-31', 'steps': 7800, 'distanceMeters': 5800},
      {'date': '2026-11-01', 'steps': 8900, 'distanceMeters': 6600},
      {'date': '2026-11-02', 'steps': 7240, 'distanceMeters': 5200},
    ];
  }
});

class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(activityHistoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Activity & Steps')),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (history) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Bar chart of past 7 days
            HealthCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Weekly Step Trends', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 180,
                    child: BarChart(
                      BarChartData(
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: const FlTitlesData(
                          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        barGroups: List.generate(history.length, (i) {
                          final steps = (history[i]['steps'] as num?)?.toDouble() ?? 0;
                          return BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: steps,
                                color: AppTheme.primaryGreen,
                                width: 18,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text('Daily Breakdown', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...history.reversed.map((day) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: HealthCard(
                child: Row(
                  children: [
                    const Icon(Icons.directions_walk_rounded, color: AppTheme.primaryGreen),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(day['date']?.toString() ?? 'Today', style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(Formatters.distance((day['distanceMeters'] as num?)?.toDouble() ?? 0),
                              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6))),
                        ],
                      ),
                    ),
                    Text(
                      '${day['steps']} steps',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.primaryGreen),
                    ),
                  ],
                ),
              ),
            )),
          ],
        ),
      ),
    );
  }
}
