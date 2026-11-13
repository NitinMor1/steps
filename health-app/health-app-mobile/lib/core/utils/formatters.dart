import 'package:intl/intl.dart';

class Formatters {
  static String steps(int steps) {
    if (steps >= 1000) return '${(steps / 1000).toStringAsFixed(1)}k';
    return steps.toString();
  }

  static String distance(double meters) {
    if (meters >= 1000) return '${(meters / 1000).toStringAsFixed(2)} km';
    return '${meters.toStringAsFixed(0)} m';
  }

  static String calories(double kcal) => '${kcal.toStringAsFixed(0)} kcal';

  static String water(int ml) {
    if (ml >= 1000) return '${(ml / 1000).toStringAsFixed(1)} L';
    return '$ml ml';
  }

  static String duration(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }

  static String date(DateTime d) => DateFormat('MMM d, yyyy').format(d);
  static String time(DateTime d) => DateFormat('h:mm a').format(d);
  static String greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning ☀️';
    if (hour < 17) return 'Good afternoon 🌤️';
    return 'Good evening 🌙';
  }
}
