import 'package:flutter/material.dart';
import '../../../../core/widgets/health_card.dart';
import '../../../../app/app_theme.dart';

class SleepScreen extends StatelessWidget {
  const SleepScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sleep Tracking')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HealthCard(
            child: Column(
              children: [
                const Icon(Icons.bedtime_rounded, size: 48, color: AppTheme.sleepColor),
                const SizedBox(height: 12),
                const Text('7h 20m', style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold)),
                const Text('Last Night Sleep Duration'),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: const [
                    Column(children: [Text('Bedtime', style: TextStyle(color: Colors.grey)), Text('11:15 PM', style: TextStyle(fontWeight: FontWeight.bold))]),
                    Column(children: [Text('Wake up', style: TextStyle(color: Colors.grey)), Text('06:35 AM', style: TextStyle(fontWeight: FontWeight.bold))]),
                    Column(children: [Text('Deep Sleep', style: TextStyle(color: Colors.grey)), Text('1h 45m', style: TextStyle(fontWeight: FontWeight.bold))]),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
