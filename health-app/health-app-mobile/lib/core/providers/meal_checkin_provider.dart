import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/health_profile.dart';
import '../models/meal_checkin.dart';
import '../services/health_calculator.dart';

/// Holds a meal slot tapped from an offline scheduled notification so the
/// dashboard can open its 1-tap check-in sheet immediately.
final pendingMealPromptProvider = StateProvider<MealSlot?>((ref) => null);

class MealCheckinState {
  final Map<MealSlot, String> todaySelections;
  final Map<String, Map<MealSlot, String>> historyByDate;
  final bool isLoaded;

  const MealCheckinState({
    this.todaySelections = const {},
    this.historyByDate = const {},
    this.isLoaded = false,
  });

  MealOption? selectedOption(MealSlot slot) {
    return MealCheckinCatalog.findOption(slot, todaySelections[slot]);
  }

  int get todayEatenCalories {
    var total = 0;
    for (final slot in MealSlot.values) {
      total += selectedOption(slot)?.approxCalories ?? 0;
    }
    return total;
  }

  int get loggedCount => todaySelections.length;

  MealCheckinState copyWith({
    Map<MealSlot, String>? todaySelections,
    Map<String, Map<MealSlot, String>>? historyByDate,
    bool? isLoaded,
  }) {
    return MealCheckinState(
      todaySelections: todaySelections ?? this.todaySelections,
      historyByDate: historyByDate ?? this.historyByDate,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

final mealCheckinProvider =
    StateNotifierProvider<MealCheckinNotifier, MealCheckinState>((ref) {
  return MealCheckinNotifier();
});

class MealCheckinNotifier extends StateNotifier<MealCheckinState> {
  static const String _kStorageKey = 'daily_meal_checkins_v1';

  MealCheckinNotifier() : super(const MealCheckinState()) {
    _load();
  }

  String _todayKey() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kStorageKey);
    final today = _todayKey();
    final history = <String, Map<MealSlot, String>>{};

    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          final slotMap = <MealSlot, String>{};
          final inner = entry.value;
          if (inner is Map<String, dynamic>) {
            for (final item in inner.entries) {
              final slot = MealSlotInfo.fromKey(item.key);
              if (slot != null && item.value is String) {
                slotMap[slot] = item.value as String;
              }
            }
          }
          if (slotMap.isNotEmpty) {
            history[entry.key] = slotMap;
          }
        }
      } catch (_) {
        // Ignore malformed local cache
      }
    }

    state = MealCheckinState(
      todaySelections: Map<MealSlot, String>.from(history[today] ?? const {}),
      historyByDate: history,
      isLoaded: true,
    );
  }

  Future<void> selectOption(MealSlot slot, MealOption option) async {
    final today = _todayKey();
    final updatedToday = Map<MealSlot, String>.from(state.todaySelections)
      ..[slot] = option.id;

    final updatedHistory =
        Map<String, Map<MealSlot, String>>.from(state.historyByDate)
          ..[today] = updatedToday;

    // Keep last 14 days only
    final sortedKeys = updatedHistory.keys.toList()..sort();
    while (sortedKeys.length > 14) {
      updatedHistory.remove(sortedKeys.removeAt(0));
    }

    state = state.copyWith(
      todaySelections: updatedToday,
      historyByDate: updatedHistory,
      isLoaded: true,
    );

    final encoded = <String, Map<String, String>>{};
    for (final dayEntry in updatedHistory.entries) {
      encoded[dayEntry.key] = {
        for (final s in dayEntry.value.entries) s.key.key: s.value,
      };
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kStorageKey, jsonEncode(encoded));
  }

  DailyWeightBalance evaluateTodayBalance({
    required HealthProfile? profile,
    required int todaySteps,
    required double activeCalories,
  }) {
    final bio = profile?.biometric ?? const BiometricProfile();
    final dailyBmr = HealthCalculator.calculateDailyBmr(bio);
    final restingSoFar = HealthCalculator.calculateRestingCaloriesToday(bio);
    final burnedSoFar = (restingSoFar + activeCalories).round();
    final fullDayBurn = (dailyBmr + activeCalories).round();
    final eaten = state.todayEatenCalories;
    final loggedCount = state.loggedCount;

    if (loggedCount == 0) {
      return DailyWeightBalance(
        eatenCalories: 0,
        burnedSoFarCalories: burnedSoFar,
        fullDayBurnCalories: fullDayBurn,
        netCalories: -activeCalories.round(),
        estimatedWeightChangeGrams: -(activeCalories / 7.7),
        extraStepsNeeded: 0,
        loggedCount: 0,
        tier: activeCalories >= 200
            ? WeightVerdictTier.slightLoss
            : WeightVerdictTier.neutral,
        headline:
            'Tap Breakfast, Lunch, Chai ya Dinner below — 1 second mein aaj ka weight verdict dekho.',
      );
    }

    final net = eaten - burnedSoFar;
    final grams = net / 7.7; // ~7,700 kcal per kg body weight
    final activeKcalPerStep =
        HealthCalculator.calculateActiveCalories(1000, bio) / 1000.0;
    final stepsPerKcal = activeKcalPerStep > 0 ? (1.0 / activeKcalPerStep) : 25.0;
    final extraSteps = net > 80 ? (net * stepsPerKcal).round() : 0;

    final WeightVerdictTier tier;
    final String headline;

    if (net <= -350) {
      tier = WeightVerdictTier.loss;
      headline =
          'Solid deficit! Aaj ~${(-grams).round()}g fat loss track par hai — keep going.';
    } else if (net <= -100) {
      tier = WeightVerdictTier.slightLoss;
      headline =
          'Aaj halka deficit hai (~${(-grams).round()}g loss). Thoda aur chaloge toh aur tez hoga.';
    } else if (net < 100) {
      tier = WeightVerdictTier.neutral;
      headline =
          'Aaj weight neutral/steady zone mein hai — ~1,500 steps aur chalne se loss zone mein aa jaoge.';
    } else if (net < 350) {
      tier = WeightVerdictTier.slightGain;
      headline =
          'Aaj thoda surplus hua — balance karne ke liye ~$extraSteps steps aur chalo.';
    } else {
      tier = WeightVerdictTier.gain;
      headline =
          'Aaj heavy intake raha — target par wapas aane ke liye ~$extraSteps steps aur chalo.';
    }

    return DailyWeightBalance(
      eatenCalories: eaten,
      burnedSoFarCalories: burnedSoFar,
      fullDayBurnCalories: fullDayBurn,
      netCalories: net,
      estimatedWeightChangeGrams: grams,
      extraStepsNeeded: extraSteps,
      loggedCount: loggedCount,
      tier: tier,
      headline: headline,
    );
  }
}
