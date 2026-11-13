import 'package:flutter/material.dart';
import '../../../../core/widgets/health_card.dart';
import '../../../../app/app_theme.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  String _selected = 'WALKING';
  bool _active = false;
  int _seconds = 0;

  final _types = [
    {'id': 'WALKING', 'label': 'Walk', 'icon': Icons.directions_walk_rounded},
    {'id': 'RUNNING', 'label': 'Run', 'icon': Icons.directions_run_rounded},
    {'id': 'CYCLING', 'label': 'Cycle', 'icon': Icons.directions_bike_rounded},
    {'id': 'GYM', 'label': 'Gym', 'icon': Icons.fitness_center_rounded},
    {'id': 'YOGA', 'label': 'Yoga', 'icon': Icons.self_improvement_rounded},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Workout Tracker')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HealthCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Choose Activity', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  children: _types.map((t) {
                    final isSel = _selected == t['id'];
                    return ChoiceChip(
                      selected: isSel,
                      label: Text(t['label'] as String),
                      avatar: Icon(t['icon'] as IconData, size: 18),
                      selectedColor: AppTheme.activityColor,
                      onSelected: _active ? null : (_) => setState(() => _selected = t['id'] as String),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (_active)
            HealthCard(
              child: Column(
                children: [
                  const Text('Active Session', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 8),
                  Text('${(_seconds ~/ 60).toString().padLeft(2, '0')}:${(_seconds % 60).toString().padLeft(2, '0')}',
                      style: const TextStyle(fontSize: 54, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('GPS Route Tracking Active', style: TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: _active ? Colors.red : AppTheme.activityColor,
            ),
            onPressed: () => setState(() => _active = !_active),
            icon: Icon(_active ? Icons.stop_rounded : Icons.play_arrow_rounded),
            label: Text(_active ? 'End Workout' : 'Start $_selected'),
          ),
        ],
      ),
    );
  }
}
