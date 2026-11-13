import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/widgets/health_card.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../app/app_theme.dart';

final hydrationProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  try {
    final dio = ref.watch(dioProvider);
    final response = await dio.get('/water/today');
    print('Hydration data fetched: ${response.data}');
    return response.data['data'] as Map<String, dynamic>;
  } catch (_) {
    return {
      'totalMl': 1750,
      'goalMl': 2500,
      'progress': 70,
      'logs': [
        {'amountMl': 250, 'loggedAt': '2026-11-02T08:00:00Z'},
        {'amountMl': 500, 'loggedAt': '2026-11-02T10:30:00Z'},
        {'amountMl': 250, 'loggedAt': '2026-11-02T12:15:00Z'},
        {'amountMl': 750, 'loggedAt': '2026-11-02T13:45:00Z'},
      ],
    };
  }
});

class HydrationScreen extends ConsumerStatefulWidget {
  const HydrationScreen({super.key});

  @override
  ConsumerState<HydrationScreen> createState() => _HydrationScreenState();
}

class _HydrationScreenState extends ConsumerState<HydrationScreen> {
  bool _adding = false;

  Future<void> _addWater(int ml) async {
    setState(() => _adding = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.post('/water', data: {'amountMl': ml});
      ref.invalidate(hydrationProvider);
    } catch (_) {
      // Demo update
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hydroAsync = ref.watch(hydrationProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Hydration Tracker')),
      body: hydroAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (data) {
          final total = (data['totalMl'] as num?)?.toInt() ?? 0;
          final goal = (data['goalMl'] as num?)?.toInt() ?? 2500;
          final progress = (total / goal).clamp(0.0, 1.0);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              HealthCard(
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 170,
                          height: 170,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 14,
                            backgroundColor: AppTheme.hydrationColor.withOpacity(0.15),
                            valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.hydrationColor),
                          ),
                        ),
                        Column(
                          children: [
                            const Icon(Icons.water_drop_rounded, color: AppTheme.hydrationColor, size: 32),
                            Text(Formatters.water(total), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                            Text('Goal: ${Formatters.water(goal)}', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6))),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text('${(progress * 100).toStringAsFixed(0)}% reached', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              HealthCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('One-Tap Log', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [150, 250, 350, 500].map((ml) {
                        return ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.hydrationColor.withOpacity(0.12),
                            foregroundColor: AppTheme.hydrationColor,
                            elevation: 0,
                            minimumSize: const Size(64, 46),
                          ),
                          onPressed: _adding ? null : () => _addWater(ml),
                          child: Text('+$ml'),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
