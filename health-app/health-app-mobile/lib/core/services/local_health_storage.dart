import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Local (Hive-equivalent) storage for guest / offline data
// Using shared_preferences as the backing store (no code-gen needed).
// All guest health records live here until the user signs up.
// ─────────────────────────────────────────────────────────────────────────────

class LocalHealthStorage {
  static const _kStepsLog = 'local_steps_log';
  static const _kWaterLog = 'local_water_log';
  static const _kNutritionLog = 'local_nutrition_log';
  static const _kSleepLog = 'local_sleep_log';
  static const _kWorkoutLog = 'local_workout_log';
  static const _kWeightLog = 'local_weight_log';

  final SharedPreferences _prefs;

  // Public named constructor so bootstrap.dart can create it with a pre-loaded prefs
  LocalHealthStorage.fromPrefs(this._prefs);

  // Private constructor alias for internal use
  LocalHealthStorage._(this._prefs);

  static Future<LocalHealthStorage> init() async {
    final prefs = await SharedPreferences.getInstance();
    return LocalHealthStorage._(prefs);
  }

  // ── Generic helpers ───────────────────────────────────────────────────────
  List<Map<String, dynamic>> _getList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> _setList(String key, List<Map<String, dynamic>> list) async {
    await _prefs.setString(key, jsonEncode(list));
  }

  Future<void> _append(String key, Map<String, dynamic> entry) async {
    final list = _getList(key);
    list.add({...entry, '_id': DateTime.now().millisecondsSinceEpoch.toString()});
    await _setList(key, list);
  }

  // ── Steps ─────────────────────────────────────────────────────────────────
  Future<void> saveSteps({required int steps, required double distanceMeters, required double calories}) async {
    await _append(_kStepsLog, {
      'steps': steps,
      'distanceMeters': distanceMeters,
      'calories': calories,
      'date': DateTime.now().toIso8601String(),
    });
  }

  /// Archive full daily summary when 12:00 AM midnight passes
  Future<void> archiveDailySummary({
    required String date,
    required int steps,
    required double distanceMeters,
    required double calories,
    required int activeMinutes,
  }) async {
    final list = _getList('daily_activity_history');
    list.removeWhere((e) => e['date'] == date);
    list.add({
      'date': date,
      'steps': steps,
      'distanceMeters': distanceMeters,
      'calories': calories,
      'activeMinutes': activeMinutes,
      'archivedAt': DateTime.now().toIso8601String(),
    });
    await _setList('daily_activity_history', list);
  }

  List<Map<String, dynamic>> getDailyHistory() => _getList('daily_activity_history');

  List<Map<String, dynamic>> getStepsLog() => _getList(_kStepsLog);

  // ── Water ─────────────────────────────────────────────────────────────────
  Future<void> saveWater({required int amountMl}) async {
    await _append(_kWaterLog, {
      'amountMl': amountMl,
      'loggedAt': DateTime.now().toIso8601String(),
    });
  }

  List<Map<String, dynamic>> getWaterLog() => _getList(_kWaterLog);

  int getTodayWaterMl() {
    final today = DateTime.now();
    return getWaterLog()
        .where((e) {
          final d = DateTime.tryParse(e['loggedAt'] as String? ?? '');
          return d != null && d.day == today.day && d.month == today.month && d.year == today.year;
        })
        .fold(0, (sum, e) => sum + ((e['amountMl'] as num?)?.toInt() ?? 0));
  }

  // ── Nutrition ─────────────────────────────────────────────────────────────
  Future<void> saveMeal({
    required String mealType,
    required String foodName,
    required double calories,
    double protein = 0,
    double carbs = 0,
    double fat = 0,
  }) async {
    await _append(_kNutritionLog, {
      'mealType': mealType,
      'foodName': foodName,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'loggedAt': DateTime.now().toIso8601String(),
    });
  }

  List<Map<String, dynamic>> getNutritionLog() => _getList(_kNutritionLog);

  // ── Sleep ─────────────────────────────────────────────────────────────────
  Future<void> saveSleep({required DateTime startedAt, required DateTime endedAt}) async {
    final durationSec = endedAt.difference(startedAt).inSeconds;
    await _append(_kSleepLog, {
      'startedAt': startedAt.toIso8601String(),
      'endedAt': endedAt.toIso8601String(),
      'durationSec': durationSec,
    });
  }

  List<Map<String, dynamic>> getSleepLog() => _getList(_kSleepLog);

  // ── Workout ───────────────────────────────────────────────────────────────
  Future<void> saveWorkout({
    required String type,
    required int durationSec,
    double? calories,
    double? distanceMeters,
  }) async {
    await _append(_kWorkoutLog, {
      'type': type,
      'durationSec': durationSec,
      'calories': calories,
      'distanceMeters': distanceMeters,
      'startedAt': DateTime.now().toIso8601String(),
    });
  }

  List<Map<String, dynamic>> getWorkoutLog() => _getList(_kWorkoutLog);

  // ── Weight ────────────────────────────────────────────────────────────────
  Future<void> saveWeight({required double weightKg, double? bodyFat, DateTime? recordedAt}) async {
    await _append(_kWeightLog, {
      'weightKg': weightKg,
      'bodyFat': bodyFat,
      'loggedAt': (recordedAt ?? DateTime.now()).toIso8601String(),
    });
  }

  List<Map<String, dynamic>> getWeightLog() => _getList(_kWeightLog);

  // ── Export all local data (for migration when guest signs up) ─────────────
  Map<String, dynamic> exportAll() => {
        'steps': getStepsLog(),
        'water': getWaterLog(),
        'nutrition': getNutritionLog(),
        'sleep': getSleepLog(),
        'workouts': getWorkoutLog(),
        'weight': getWeightLog(),
      };

  /// Clear all local data after successful cloud migration or account switch
  Future<void> clearAll() async {
    for (final key in [
      _kStepsLog,
      _kWaterLog,
      _kNutritionLog,
      _kSleepLog,
      _kWorkoutLog,
      _kWeightLog,
      'daily_activity_history',
    ]) {
      await _prefs.remove(key);
    }
  }
}
