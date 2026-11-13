import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/health_card.dart';
import '../../../../app/app_theme.dart';

class HealthScreen extends StatelessWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Health Metrics')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Tile(title: 'Sleep Duration', subtitle: '7h 20m last night', icon: Icons.bedtime_rounded, color: AppTheme.sleepColor, onTap: () => context.push('/sleep')),
          _Tile(title: 'Heart Rate', subtitle: '72 bpm resting', icon: Icons.favorite_rounded, color: Colors.red, onTap: () {}),
          _Tile(title: 'Blood Pressure', subtitle: '120/80 mmHg', icon: Icons.monitor_heart_outlined, color: Colors.deepOrange, onTap: () {}),
          _Tile(title: 'Weight & BMI', subtitle: '70.0 kg (BMI 22.4)', icon: Icons.monitor_weight_outlined, color: Colors.green, onTap: () {}),
          _Tile(title: 'Blood Oxygen (SpO2)', subtitle: '98% normal', icon: Icons.air_rounded, color: AppTheme.hydrationColor, onTap: () {}),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _Tile({required this.title, required this.subtitle, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: HealthCard(
        onTap: onTap,
        child: Row(
          children: [
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color)),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              Text(subtitle, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6))),
            ])),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}
