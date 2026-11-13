import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/step_tracker_service.dart';
import '../../../../core/widgets/metric_card.dart';
import '../../../../core/widgets/health_card.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../app/app_theme.dart';

final dashboardProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  try {
    final dio = ref.watch(dioProvider);
    final response = await dio.get('/dashboard/today');
    print('Dashboard data fetched: ${response.data}');
    return response.data['data'] as Map<String, dynamic>;
  } catch (_) {
    // Return standard mock data if backend not currently running
    return {
      'date': '2026-11-02',
      'steps': {'value': 7240, 'goal': 10000, 'progress': 72.4},
      'distance': {'value': 5.2, 'unit': 'km'},
      'calories': {'active': 320, 'resting': 1450, 'unit': 'kcal'},
      'water': {'consumed': 1500, 'goal': 2500, 'unit': 'ml', 'progress': 60},
      'sleep': {'durationMinutes': 440},
      'wellnessScore': 78,
    };
  }
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashAsync = ref.watch(dashboardProvider);
    final stepState = ref.watch(stepTrackerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(Formatters.greeting(), style: Theme.of(context).textTheme.bodySmall),
            const Text('Your Health Today', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.smart_toy_outlined, color: AppTheme.sleepColor),
            tooltip: 'AI Health Coach',
            onPressed: () => context.push('/ai-assistant'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(dashboardProvider),
        child: dashAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (data) {
            // Live sensor values take priority over stale cache
            final liveSteps = stepState.todaySteps > 0
                ? stepState.todaySteps
                : ((data['steps']?['value'] as num?)?.toInt() ?? 0);
            final liveCalories = stepState.activeCalories > 0
                ? stepState.activeCalories
                : ((data['calories']?['active'] as num?)?.toDouble() ?? 0);
            final liveDistanceKm = stepState.distanceKm > 0
                ? stepState.distanceKm
                : ((data['distance']?['value'] as num?)?.toDouble() ?? 0.0);
            final progressPercent = stepState.todaySteps > 0
                ? stepState.progressPercent
                : ((data['steps']?['progress'] as num?)?.toDouble() ?? 0.0);

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Wellness score card
                _WellnessScoreCard(score: (data['wellnessScore'] as num?)?.toInt() ?? 78),
                const SizedBox(height: 16),

                // Metrics Grid
                GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.05,
                  children: [
                    MetricCard(
                      title: 'Steps',
                      value: Formatters.steps(liveSteps),
                      subtitle: 'Goal: ${Formatters.steps((data['steps']?['goal'] as num?)?.toInt() ?? 10000)}',
                      icon: Icons.directions_walk_rounded,
                      color: AppTheme.primaryGreen,
                      progress: progressPercent,
                      onTap: () => context.go('/activity'),
                    ),
                    MetricCard(
                      title: 'Calories',
                      value: Formatters.calories(liveCalories),
                      subtitle: 'Active kcal',
                      icon: Icons.local_fire_department_rounded,
                      color: AppTheme.activityColor,
                      onTap: () => context.go('/activity'),
                    ),
                    MetricCard(
                      title: 'Water',
                      value: Formatters.water((data['water']?['consumed'] as num?)?.toInt() ?? 0),
                      subtitle: 'Goal: ${Formatters.water((data['water']?['goal'] as num?)?.toInt() ?? 2500)}',
                      icon: Icons.water_drop_rounded,
                      color: AppTheme.hydrationColor,
                      progress: (data['water']?['progress'] as num?)?.toDouble() ?? 0,
                      onTap: () => context.push('/hydration'),
                    ),
                    MetricCard(
                      title: 'Distance',
                      value: '${liveDistanceKm.toStringAsFixed(2)} km',
                      icon: Icons.route_rounded,
                      color: const Color(0xFF38A169),
                      onTap: () => context.go('/activity'),
                    ),
                  ],
                ),
              const SizedBox(height: 16),

              // Sleep card
              HealthCard(
                onTap: () => context.push('/sleep'),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.sleepColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.bedtime_rounded, color: AppTheme.sleepColor),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Last Night Sleep', style: TextStyle(fontSize: 13, color: Colors.grey)),
                          Text(
                            Formatters.duration(((data['sleep']?['durationMinutes'] as num?)?.toInt() ?? 420) * 60),
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Quick Actions
              HealthCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Quick Actions', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _QuickAction(icon: Icons.water_drop_rounded, label: 'Add Water', color: AppTheme.hydrationColor, onTap: () => context.push('/hydration')),
                        _QuickAction(icon: Icons.fitness_center_rounded, label: 'Workout', color: AppTheme.activityColor, onTap: () => context.push('/workout')),
                        _QuickAction(icon: Icons.restaurant_rounded, label: 'Nutrition', color: const Color(0xFF48BB78), onTap: () => context.push('/nutrition')),
                        _QuickAction(icon: Icons.smart_toy_outlined, label: 'AI Coach', color: AppTheme.sleepColor, onTap: () => context.push('/ai-assistant')),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 80),
            ],
          );
    }  ),
      ),
    );
  }
}

class _WellnessScoreCard extends StatelessWidget {
  final int score;
  const _WellnessScoreCard({required this.score});

  @override
  Widget build(BuildContext context) {
    final color = score >= 70 ? AppTheme.primaryGreen : score >= 40 ? AppTheme.activityColor : Colors.red;
    return HealthCard(
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 68,
                height: 68,
                child: CircularProgressIndicator(
                  value: score / 100,
                  strokeWidth: 7,
                  backgroundColor: color.withOpacity(0.15),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
              Text('$score', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Daily Wellness Score', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                const SizedBox(height: 4),
                Text(
                  score >= 70 ? 'Optimal wellness balance today! 🌟' : 'Keep moving to boost your score! 💪',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.65), fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(16)),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
