import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/smart_notification_models.dart';
import '../network/dio_client.dart';

final smartFeedProvider = FutureProvider<List<SmartAlertItem>>((ref) async {
  final dio = ref.watch(dioClientProvider);
  try {
    final response = await dio.get('/notifications/feed');
    final list = response.data as List<dynamic>;
    return list.map((e) => SmartAlertItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    return const [
      SmartAlertItem(
        id: 'notif-1',
        type: 'MORNING_BRIEFING',
        time: '8:00 AM',
        title: 'Morning Briefing ☀️',
        body: 'Good morning! Yesterday you walked 8,450 steps and burned 320 calories. Your goal today is 10,000 steps. Let\'s beat yesterday!',
        createdAt: 'Today',
      ),
      SmartAlertItem(
        id: 'notif-2',
        type: 'FRIEND_UPDATE',
        time: '2:30 PM',
        title: 'Friend Alert 🏃',
        body: 'Aman just completed 10,000 steps. You are only 1,200 steps behind him. Can you catch up?',
        createdAt: 'Today',
      ),
      SmartAlertItem(
        id: 'notif-3',
        type: 'BATTLE_REMINDER',
        time: '7:00 PM',
        title: 'Squad Battle Alert ⚔️',
        body: 'Your team (The Night Walkers) needs 5,000 more steps to win this week\'s battle!',
        createdAt: 'Today',
      ),
      SmartAlertItem(
        id: 'notif-4',
        type: 'DAILY_SUMMARY',
        time: '9:00 PM',
        title: 'Daily Summary 🌟',
        body: 'Amazing! You walked 9,250 steps today. Just 750 away from your goal.',
        createdAt: 'Today',
      ),
    ];
  }
});
