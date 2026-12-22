import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/health_profile.dart';
import '../models/meal_checkin.dart';
import '../network/dio_client.dart';
import '../providers/auth_provider.dart';
import '../services/health_calculator.dart';
import '../services/meal_checkin_repository.dart';
import '../services/notification_service.dart';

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

  Map<MealSlot, String> selectionsForDate(String dateKey) {
    return historyByDate[dateKey] ?? const {};
  }

  MealOption? selectedOptionForDate(String dateKey, MealSlot slot) {
    return MealCheckinCatalog.findOption(slot, selectionsForDate(dateKey)[slot]);
  }

  int eatenCaloriesForDate(String dateKey) {
    var total = 0;
    for (final slot in MealSlot.values) {
      total += selectedOptionForDate(dateKey, slot)?.approxCalories ?? 0;
    }
    return total;
  }

  int loggedCountForDate(String dateKey) => selectionsForDate(dateKey).length;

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
  return MealCheckinNotifier(ref);
});

class MealCheckinNotifier extends StateNotifier<MealCheckinState>
    with WidgetsBindingObserver {
  final Ref _ref;
  StreamSubscription<MealSlot>? _notifUpdateSub;

  MealCheckinNotifier(this._ref) : super(const MealCheckinState()) {
    WidgetsBinding.instance.addObserver(this);
    _notifUpdateSub = NotificationService().onMealCheckinUpdated.listen((_) {
      reloadFromStorage();
    });
    _ref.listen(authProvider, (previous, next) {
      if (previous?.valueOrNull?.id != next.valueOrNull?.id) {
        _loadAndSync();
      }
    });
    _loadAndSync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      reloadFromStorage();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notifUpdateSub?.cancel();
    super.dispose();
  }

  String _todayKey() => MealCheckinRepository.todayKey();

  Future<void> reloadFromStorage() async {
    final history = await MealCheckinRepository.loadHistory();
    final today = _todayKey();
    state = MealCheckinState(
      todaySelections: Map<MealSlot, String>.from(history[today] ?? const {}),
      historyByDate: history,
      isLoaded: true,
    );
    await _syncWithBackendIfLoggedIn();
  }

  Future<void> _loadAndSync() async {
    await reloadFromStorage();
  }

  Future<void> _syncWithBackendIfLoggedIn() async {
    final user = _ref.read(authProvider).valueOrNull;
    if (user == null || user.isGuest) return;
    final dio = _ref.read(dioProvider);
    await MealCheckinRepository.syncPendingToBackend(dioOverride: dio);
    final merged = await MealCheckinRepository.fetchAndMergeFromBackend(dio);
    final today = _todayKey();
    state = MealCheckinState(
      todaySelections: Map<MealSlot, String>.from(merged[today] ?? const {}),
      historyByDate: merged,
      isLoaded: true,
    );
  }

  Future<void> selectOption(
    MealSlot slot,
    MealOption option, {
    String? dateKey,
  }) async {
    final updatedHistory = await MealCheckinRepository.saveLocalAndEnqueue(
      slot,
      option,
      source: 'app_manual',
      dateKey: dateKey,
    );
    await NotificationService().cancelSlotMealNotification(
      slot,
      dateKey: dateKey ?? _todayKey(),
    );
    final today = _todayKey();
    state = state.copyWith(
      todaySelections:
          Map<MealSlot, String>.from(updatedHistory[today] ?? const {}),
      historyByDate: updatedHistory,
      isLoaded: true,
    );

    final user = _ref.read(authProvider).valueOrNull;
    if (user != null && !user.isGuest) {
      await MealCheckinRepository.syncPendingToBackend(
        dioOverride: _ref.read(dioProvider),
      );
    }
  }

  DailyWeightBalance evaluateBalanceForDate({
    required String dateKey,
    required HealthProfile? profile,
    required int steps,
    required double activeCalories,
  }) {
    final isToday = dateKey == _todayKey();
    final bio = profile?.biometric ?? const BiometricProfile();
    final dailyBmr = HealthCalculator.calculateDailyBmr(bio);
    final restingKcal = isToday
        ? HealthCalculator.calculateRestingCaloriesToday(bio)
        : dailyBmr;
    final burnedKcal = (restingKcal + activeCalories).round();
    final fullDayBurn = (dailyBmr + activeCalories).round();
    final eaten = state.eatenCaloriesForDate(dateKey);
    final loggedCount = state.loggedCountForDate(dateKey);

    if (loggedCount == 0) {
      return DailyWeightBalance(
        eatenCalories: 0,
        burnedSoFarCalories: burnedKcal,
        fullDayBurnCalories: fullDayBurn,
        netCalories: -activeCalories.round(),
        estimatedWeightChangeGrams: -(activeCalories / 7.7),
        extraStepsNeeded: 0,
        loggedCount: 0,
        tier: activeCalories >= 200
            ? WeightVerdictTier.slightLoss
            : WeightVerdictTier.neutral,
        headline: isToday
            ? 'Daily Check-in button se aaj ka meal log karo aur real-time weight balance dekho.'
            : 'Is din koi meal check-in log nahi hua — neeche se add kar sakte ho.',
      );
    }

    final net = eaten - burnedKcal;
    final grams = net / 7.7;
    final activeKcalPerStep =
        HealthCalculator.calculateActiveCalories(1000, bio) / 1000.0;
    final stepsPerKcal = activeKcalPerStep > 0 ? (1.0 / activeKcalPerStep) : 25.0;
    final extraSteps = net > 80 ? (net * stepsPerKcal).round() : 0;
    final isGainGoal = profile != null &&
        profile.targetWeightKg > 0 &&
        profile.targetWeightKg > profile.currentWeightKg + 0.4;

    final WeightVerdictTier tier;
    final String headline;

    if (net <= -350) {
      tier = WeightVerdictTier.loss;
      headline = isGainGoal
          ? 'Is din ~${(-grams).round()}g deficit raha — weight gain goal ke liye thoda aur nutrition add karo.'
          : 'Solid deficit! ~${(-grams).round()}g fat loss track par — keep going.';
    } else if (net <= -100) {
      tier = WeightVerdictTier.slightLoss;
      headline = isGainGoal
          ? 'Halka deficit (~${(-grams).round()}g). Target weight ke liye balanced meal lo.'
          : 'Halka deficit (~${(-grams).round()}g loss). Thoda aur chaloge toh aur tez hoga.';
    } else if (net < 100) {
      tier = WeightVerdictTier.neutral;
      headline = isGainGoal
          ? 'Weight neutral zone mein raha — healthy surplus ke liye ek nutritious snack add karo.'
          : 'Weight neutral/steady zone mein raha — ~1,500 steps aur chalne se loss zone mein aa jaoge.';
    } else if (net < 350) {
      tier = WeightVerdictTier.slightGain;
      headline = isGainGoal
          ? 'Badhiya! +${grams.round()}g healthy surplus raha — weight gain goal ke track par.'
          : 'Thoda surplus raha — balance karne ke liye ~$extraSteps steps aur chalo.';
    } else {
      tier = WeightVerdictTier.gain;
      headline = isGainGoal
          ? '+${grams.round()}g surplus raha — weight gain goal ke hisaab se strong intake.'
          : 'Heavy intake raha — target par wapas aane ke liye ~$extraSteps steps aur chalo.';
    }

    return DailyWeightBalance(
      eatenCalories: eaten,
      burnedSoFarCalories: burnedKcal,
      fullDayBurnCalories: fullDayBurn,
      netCalories: net,
      estimatedWeightChangeGrams: grams,
      extraStepsNeeded: extraSteps,
      loggedCount: loggedCount,
      tier: tier,
      headline: headline,
    );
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
    final isGainGoal = profile != null &&
        profile.targetWeightKg > 0 &&
        profile.targetWeightKg > profile.currentWeightKg + 0.4;

    final WeightVerdictTier tier;
    final String headline;

    if (net <= -350) {
      tier = WeightVerdictTier.loss;
      headline = isGainGoal
          ? 'Aaj ~${(-grams).round()}g deficit hai — weight gain goal ke liye thoda aur nutrition add karo.'
          : 'Solid deficit! Aaj ~${(-grams).round()}g fat loss track par hai — keep going.';
    } else if (net <= -100) {
      tier = WeightVerdictTier.slightLoss;
      headline = isGainGoal
          ? 'Aaj halka deficit hai (~${(-grams).round()}g). Target weight ke liye balanced meal lo.'
          : 'Aaj halka deficit hai (~${(-grams).round()}g loss). Thoda aur chaloge toh aur tez hoga.';
    } else if (net < 100) {
      tier = WeightVerdictTier.neutral;
      headline = isGainGoal
          ? 'Aaj weight neutral zone mein hai — healthy surplus ke liye ek nutritious snack add karo.'
          : 'Aaj weight neutral/steady zone mein hai — ~1,500 steps aur chalne se loss zone mein aa jaoge.';
    } else if (net < 350) {
      tier = WeightVerdictTier.slightGain;
      headline = isGainGoal
          ? 'Badhiya! Aaj +${grams.round()}g healthy surplus par ho — weight gain goal ke track par.'
          : 'Aaj thoda surplus hua — balance karne ke liye ~$extraSteps steps aur chalo.';
    } else {
      tier = WeightVerdictTier.gain;
      headline = isGainGoal
          ? 'Aaj +${grams.round()}g surplus hai — weight gain goal ke hisaab se strong intake raha.'
          : 'Aaj heavy intake raha — target par wapas aane ke liye ~$extraSteps steps aur chalo.';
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
