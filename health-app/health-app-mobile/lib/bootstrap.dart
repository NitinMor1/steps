import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/services/local_health_storage.dart';
import 'core/services/notification_service.dart';

// Singleton — initialized once at startup, reused everywhere
LocalHealthStorage? _localHealthStorage;
LocalHealthStorage get localHealthStorage {
  assert(_localHealthStorage != null, 'Call bootstrap() before accessing localHealthStorage');
  return _localHealthStorage!;
}

Future<void> bootstrap() async {
  final prefs = await SharedPreferences.getInstance();
  _localHealthStorage = LocalHealthStorage.fromPrefs(prefs);
  // Initialize notifications asynchronously so runApp() is never blocked
  unawaited(NotificationService().init());
}
