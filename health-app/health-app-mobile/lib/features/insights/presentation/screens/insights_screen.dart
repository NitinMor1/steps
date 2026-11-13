import 'package:flutter/material.dart';
import '../../../../core/widgets/health_card.dart';
import '../../../../app/app_theme.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Health Insights')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Weekly Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: const [
              _InsightCard(title: 'Daily Avg Steps', value: '8,420', icon: Icons.directions_walk_rounded, color: AppTheme.primaryGreen),
              _InsightCard(title: 'Total Active Days', value: '6 of 7', icon: Icons.calendar_today_rounded, color: AppTheme.activityColor),
              _InsightCard(title: 'Total Calories', value: '2,180 kcal', icon: Icons.local_fire_department_rounded, color: Colors.red),
              _InsightCard(title: 'Avg Sleep Time', value: '7h 20m', icon: Icons.bedtime_rounded, color: AppTheme.sleepColor),
            ],
          ),
          const SizedBox(height: 16),
          HealthCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('AI Health Tip', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                Text(
                  'Your activity on weekends is 25% higher than weekdays. Consider adding a 15-minute lunchtime walk on weekdays to balance your step streak!',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _InsightCard({required this.title, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return HealthCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(title, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6))),
        ],
      ),
    );
  }
}
