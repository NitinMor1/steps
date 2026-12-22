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
  final Map<String, int> extraCaloriesByDate;
  final Map<String, Map<MealSlot, double>> portionsByDate;
  final bool isLoaded;

  const MealCheckinState({
    this.todaySelections = const {},
    this.historyByDate = const {},
    this.extraCaloriesByDate = const {},
    this.portionsByDate = const {},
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

  double portionForDate(String dateKey, MealSlot slot) {
    return portionsByDate[dateKey]?[slot] ?? 1.0;
  }

  int extraCaloriesForDate(String dateKey) {
    return extraCaloriesByDate[dateKey] ?? 0;
  }

  int eatenCaloriesForDate(String dateKey) {
    var total = 0;
    for (final slot in MealSlot.values) {
      final base = selectedOptionForDate(dateKey, slot)?.approxCalories ?? 0;
      final mult = portionForDate(dateKey, slot);
      total += (base * mult).round();
    }
    total += extraCaloriesForDate(dateKey);
    return total;
  }

  int loggedCountForDate(String dateKey) => selectionsForDate(dateKey).length;

  int get todayEatenCalories => eatenCaloriesForDate(MealCheckinRepository.todayKey());

  int get loggedCount => todaySelections.length;

  MealCheckinState copyWith({
    Map<MealSlot, String>? todaySelections,
    Map<String, Map<MealSlot, String>>? historyByDate,
    Map<String, int>? extraCaloriesByDate,
    Map<String, Map<MealSlot, double>>? portionsByDate,
    bool? isLoaded,
  }) {
    return MealCheckinState(
      todaySelections: todaySelections ?? this.todaySelections,
      historyByDate: historyByDate ?? this.historyByDate,
      extraCaloriesByDate: extraCaloriesByDate ?? this.extraCaloriesByDate,
      portionsByDate: portionsByDate ?? this.portionsByDate,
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
    final extras = await MealCheckinRepository.loadExtraCalories();
    final portions = await MealCheckinRepository.loadPortions();
    final today = _todayKey();
    state = MealCheckinState(
      todaySelections: Map<MealSlot, String>.from(history[today] ?? const {}),
      historyByDate: history,
      extraCaloriesByDate: extras,
      portionsByDate: portions,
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
    state = state.copyWith(
      todaySelections: Map<MealSlot, String>.from(merged[today] ?? const {}),
      historyByDate: merged,
      isLoaded: true,
    );
  }

  Future<void> addExtraCalories(int delta, {String? dateKey}) async {
    final target = dateKey ?? _todayKey();
    final current = state.extraCaloriesForDate(target);
    final next = (current + delta).clamp(0, 3000);
    final updated = await MealCheckinRepository.saveExtraCalories(target, next);
    state = state.copyWith(extraCaloriesByDate: updated);
  }

  Future<void> resetExtraCalories({String? dateKey}) async {
    final target = dateKey ?? _todayKey();
    final updated = await MealCheckinRepository.saveExtraCalories(target, 0);
    state = state.copyWith(extraCaloriesByDate: updated);
  }

  Future<void> setPortion(MealSlot slot, double multiplier, {String? dateKey}) async {
    final target = dateKey ?? _todayKey();
    final updated =
        await MealCheckinRepository.savePortion(target, slot, multiplier);
    state = state.copyWith(portionsByDate: updated);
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
    final activityLevel = profile?.activityLevel ?? ActivityLevel.sedentary;
    final burn = HealthCalculator.calculateFullDayBurn(
      profile: bio,
      activityLevel: activityLevel,
      activeStepCalories: activeCalories,
    );
    final fullDayBurn = burn.total.round();
    final currentKg = profile?.currentWeightKg ?? bio.weightKg;
    final targetKg = profile?.targetWeightKg ?? currentKg;
    final dailyBudget = HealthCalculator.calculateDailyCalorieBudget(
      fullDayBurn: burn.total,
      currentWeightKg: currentKg,
      targetWeightKg: targetKg,
    );

    final restingSoFar = isToday
        ? HealthCalculator.calculateRestingCaloriesToday(bio) +
            (burn.neat * ((DateTime.now().hour * 60 + DateTime.now().minute) / 1440.0))
        : burn.bmr + burn.neat;
    final burnedSoFar = (restingSoFar + activeCalories).round();

    final eaten = state.eatenCaloriesForDate(dateKey);
    final extraSnacks = state.extraCaloriesForDate(dateKey);
    final loggedCount = state.loggedCountForDate(dateKey);
    final remainingBudget = dailyBudget - eaten;
    final weeklyAvgNet = _computeWeeklyAvgNet(burn.total);

    final nowHour = DateTime.now().hour;
    final isPartialDay = isToday && loggedCount < 3 && nowHour < 20;

    if (loggedCount == 0 && extraSnacks == 0) {
      return DailyWeightBalance(
        eatenCalories: 0,
        burnedSoFarCalories: burnedSoFar,
        fullDayBurnCalories: fullDayBurn,
        dailyBudgetCalories: dailyBudget,
        remainingBudgetCalories: dailyBudget,
        bmrCalories: burn.bmr.round(),
        neatCalories: burn.neat.round(),
        activeStepCalories: activeCalories.round(),
        extraSnackCalories: 0,
        netCalories: -activeCalories.round(),
        estimatedWeightChangeGrams: -(activeCalories / 7.7),
        extraStepsNeeded: 0,
        loggedCount: 0,
        isPartialDay: isToday,
        weeklyAvgNetCalories: weeklyAvgNet,
        tier: activeCalories >= 200
            ? WeightVerdictTier.slightLoss
            : WeightVerdictTier.neutral,
        headline: isToday
            ? 'Aaj ka daily budget $dailyBudget kcal hai — Log Meal se check-in start karo.'
            : 'Is din koi meal check-in log nahi hua — neeche se add kar sakte ho.',
      );
    }

    final net = eaten - fullDayBurn;
    final grams = net / 7.7;
    final activeKcalPerStep =
        HealthCalculator.calculateActiveCalories(1000, bio) / 1000.0;
    final stepsPerKcal = activeKcalPerStep > 0 ? (1.0 / activeKcalPerStep) : 25.0;
    final overBudget = eaten - dailyBudget;
    final extraSteps = overBudget > 60 ? (overBudget * stepsPerKcal).round() : 0;
    final isGainGoal = targetKg > currentKg + 0.4;

    if (isPartialDay) {
      final paceTier = overBudget > 150
          ? WeightVerdictTier.slightGain
          : (remainingBudget > 250
              ? WeightVerdictTier.slightLoss
              : WeightVerdictTier.neutral);
      final paceHeadline = remainingBudget >= 0
          ? 'Abhi tak $eaten kcal logged — aaj ke goal ke hisaab se ~$remainingBudget kcal aur le sakte ho.'
          : 'Abhi tak $eaten kcal ho chuke hain (${-remainingBudget} kcal budget se upar) — ~$extraSteps steps walk se balance hoga.';

      return DailyWeightBalance(
        eatenCalories: eaten,
        burnedSoFarCalories: burnedSoFar,
        fullDayBurnCalories: fullDayBurn,
        dailyBudgetCalories: dailyBudget,
        remainingBudgetCalories: remainingBudget,
        bmrCalories: burn.bmr.round(),
        neatCalories: burn.neat.round(),
        activeStepCalories: activeCalories.round(),
        extraSnackCalories: extraSnacks,
        netCalories: net,
        estimatedWeightChangeGrams: grams,
        extraStepsNeeded: extraSteps,
        loggedCount: loggedCount,
        isPartialDay: true,
        weeklyAvgNetCalories: weeklyAvgNet,
        tier: paceTier,
        headline: paceHeadline,
      );
    }

    final WeightVerdictTier tier;
    final String headline;

    if (net <= -350) {
      tier = WeightVerdictTier.loss;
      headline = isGainGoal
          ? 'Aaj ~${(-grams).round()}g deficit raha — weight gain goal ke liye thoda aur nutrition add karo.'
          : 'Solid deficit! ~${(-grams).round()}g fat loss track par (Burn $fullDayBurn vs Eaten $eaten kcal).';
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
          : 'Thoda surplus (+$net kcal) — balance karne ke liye ~$extraSteps steps aur chalo.';
    } else {
      tier = WeightVerdictTier.gain;
      headline = isGainGoal
          ? '+${grams.round()}g surplus raha — weight gain goal ke hisaab se strong intake.'
          : 'Heavy intake (+$net kcal) — target par wapas aane ke liye ~$extraSteps steps aur chalo.';
    }

    return DailyWeightBalance(
      eatenCalories: eaten,
      burnedSoFarCalories: burnedSoFar,
      fullDayBurnCalories: fullDayBurn,
      dailyBudgetCalories: dailyBudget,
      remainingBudgetCalories: remainingBudget,
      bmrCalories: burn.bmr.round(),
      neatCalories: burn.neat.round(),
      activeStepCalories: activeCalories.round(),
      extraSnackCalories: extraSnacks,
      netCalories: net,
      estimatedWeightChangeGrams: grams,
      extraStepsNeeded: extraSteps,
      loggedCount: loggedCount,
      isPartialDay: false,
      weeklyAvgNetCalories: weeklyAvgNet,
      tier: tier,
      headline: headline,
    );
  }

  int? _computeWeeklyAvgNet(double baselineFullDayBurn) {
    final now = DateTime.now();
    var sumNet = 0;
    var count = 0;
    for (int i = 0; i < 7; i++) {
      final d = now.subtract(Duration(days: i));
      final key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      if (state.loggedCountForDate(key) >= 2) {
        sumNet += state.eatenCaloriesForDate(key) - baselineFullDayBurn.round();
        count++;
      }
    }
    if (count == 0) return null;
    return (sumNet / count).round();
  }

  DailyWeightBalance evaluateTodayBalance({
    required HealthProfile? profile,
    required int todaySteps,
    required double activeCalories,
  }) {
    return evaluateBalanceForDate(
      dateKey: _todayKey(),
      profile: profile,
      steps: todaySteps,
      activeCalories: activeCalories,
    );
  }
}
