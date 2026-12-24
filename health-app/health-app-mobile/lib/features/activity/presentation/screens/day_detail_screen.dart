import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/home_ui.dart';
import '../../../../core/models/health_profile.dart';
import '../../../../core/models/meal_checkin.dart';
import '../../../../core/providers/activity_provider.dart';
import '../../../../core/providers/health_profile_provider.dart'
    show healthProfileProvider;
import '../../../../core/providers/meal_checkin_provider.dart';
import '../../../../core/services/health_calculator.dart';
import '../../../../core/services/profile_health_insights.dart';
import '../../../../core/services/step_tracker_service.dart';
import '../../../dashboard/presentation/widgets/meal_balance_section.dart';

Color _tierColor(WeightVerdictTier tier) => switch (tier) {
      WeightVerdictTier.loss => HomeUi.emeraldDark,
      WeightVerdictTier.slightLoss => HomeUi.emeraldAccent,
      WeightVerdictTier.neutral => HomeUi.textSecondary,
      WeightVerdictTier.slightGain => HomeUi.amberAccent,
      WeightVerdictTier.gain => HomeUi.coralAccent,
    };

class DayDetailScreen extends ConsumerWidget {
  final String dateKey; // YYYY-MM-DD

  const DayDetailScreen({super.key, required this.dateKey});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stepState = ref.watch(stepTrackerProvider);
    final historyAsync = ref.watch(activityHistoryProvider(30));
    final profile = ref.watch(healthProfileProvider).valueOrNull;
    final mealState = ref.watch(mealCheckinProvider);
    final mealNotifier = ref.read(mealCheckinProvider.notifier);

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final yesterdayStr = DateFormat('yyyy-MM-dd')
        .format(DateTime.now().subtract(const Duration(days: 1)));
    final dt = DateTime.tryParse(dateKey);

    final titleText = dateKey == todayStr
        ? 'Today · ${dt != null ? DateFormat('d MMM').format(dt) : dateKey}'
        : (dateKey == yesterdayStr
            ? 'Yesterday · ${dt != null ? DateFormat('d MMM').format(dt) : dateKey}'
            : (dt != null ? DateFormat('EEE, d MMM yyyy').format(dt) : dateKey));

    final entries = historyAsync.valueOrNull ?? const <DailyActivityEntry>[];
    final dayEntry = entries.firstWhere(
      (e) => e.date == dateKey,
      orElse: () => DailyActivityEntry(
        date: dateKey,
        steps: dateKey == todayStr ? stepState.todaySteps : 0,
        distanceMeters: dateKey == todayStr ? stepState.distanceMeters : 0,
        activeCalories: dateKey == todayStr ? stepState.activeCalories : 0,
        activeMinutes: dateKey == todayStr ? stepState.activeMinutes : 0,
      ),
    );

    final bio = profile?.biometric ?? const BiometricProfile();
    final stepGoal = stepState.stepGoal > 0 ? stepState.stepGoal : 10000;
    final activeKcal = dayEntry.activeCalories > 0
        ? dayEntry.activeCalories
        : HealthCalculator.calculateActiveCalories(dayEntry.steps, bio);
    final restingKcal = dateKey == todayStr
        ? HealthCalculator.calculateRestingCaloriesToday(bio)
        : HealthCalculator.calculateDailyBmr(bio);
    final distanceKm = dayEntry.distanceKm > 0
        ? dayEntry.distanceKm
        : HealthCalculator.calculateDistanceKm(dayEntry.steps, bio);
    final activeMins = dayEntry.activeMinutes > 0
        ? dayEntry.activeMinutes
        : HealthCalculator.calculateActiveMinutes(dayEntry.steps);

    final balance = mealNotifier.evaluateBalanceForDate(
      dateKey: dateKey,
      profile: profile,
      steps: dayEntry.steps,
      activeCalories: activeKcal,
    );

    final numberFmt = NumberFormat('#,###');
    final progress = (dayEntry.steps / stepGoal).clamp(0.0, 1.0);
    final goalMet = dayEntry.steps >= stepGoal;

    return Scaffold(
      backgroundColor: HomeUi.bgCanvas,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: HomeUi.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: HomeUi.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text(
          titleText,
          style: const TextStyle(
            color: HomeUi.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          if (goalMet)
            Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: HomeUi.subtleCardDecoration(
                radius: 12,
                color: HomeUi.mintBg,
                borderColor: HomeUi.emeraldAccent.withOpacity(0.35),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_rounded,
                      color: HomeUi.emeraldDark, size: 14),
                  SizedBox(width: 4),
                  Text(
                    'Goal Met',
                    style: TextStyle(
                      color: HomeUi.emeraldDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: HomeBackdrop(
        child: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 36),
            children: [
              // 1. Movement & Burn Hero Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: HomeUi.cardDecoration(),
                child: Column(
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 112,
                          height: 112,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 106,
                                height: 106,
                                child: CircularProgressIndicator(
                                  value: progress,
                                  strokeWidth: 9,
                                  strokeCap: StrokeCap.round,
                                  backgroundColor: HomeUi.cardElevated,
                                  valueColor: const AlwaysStoppedAnimation(
                                      HomeUi.emeraldAccent),
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    numberFmt.format(dayEntry.steps),
                                    style: const TextStyle(
                                      color: HomeUi.textPrimary,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '/ ${numberFmt.format(stepGoal)}',
                                    style: const TextStyle(
                                      color: HomeUi.mutedText,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            children: [
                              _StatLine(
                                label: 'Distance',
                                value: '${distanceKm.toStringAsFixed(2)} km',
                                color: HomeUi.skyAccent,
                              ),
                              const SizedBox(height: 10),
                              _StatLine(
                                label: 'Active Burn',
                                value: '${activeKcal.round()} kcal',
                                color: HomeUi.amberAccent,
                              ),
                              const SizedBox(height: 10),
                              _StatLine(
                                label: 'Resting BMR',
                                value: '${restingKcal.round()} kcal',
                                color: HomeUi.textSecondary,
                              ),
                              const SizedBox(height: 10),
                              _StatLine(
                                label: 'Active Time',
                                value: '$activeMins min',
                                color: HomeUi.emeraldDark,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. Calorie & Weight Balance Card
              _DayBalanceCard(balance: balance),
              const SizedBox(height: 16),

              // 3. Meals Logged on This Day
              Container(
                padding: const EdgeInsets.all(18),
                decoration: HomeUi.cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'MEALS & CHAI LOG',
                          style: TextStyle(
                            color: HomeUi.mutedText,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${mealState.loggedCountForDate(dateKey)}/4 • ${mealState.eatenCaloriesForDate(dateKey)} kcal',
                          style: const TextStyle(
                            color: HomeUi.emeraldDark,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...MealSlot.values.map((slot) {
                      final opt =
                          mealState.selectedOptionForDate(dateKey, slot);
                      final isDone = opt != null;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(15),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              showManualMealCheckinModal(
                                context,
                                ref,
                                dateKey: dateKey,
                                initialSlot: slot,
                              );
                            },
                            child: Ink(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 11,
                              ),
                              decoration: HomeUi.subtleCardDecoration(
                                radius: 15,
                                color: isDone
                                    ? HomeUi.mintBg.withOpacity(0.6)
                                    : HomeUi.cardElevated,
                                borderColor: isDone
                                    ? HomeUi.emeraldAccent.withOpacity(0.4)
                                    : HomeUi.cardBorder,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isDone
                                        ? Icons.check_circle_rounded
                                        : Icons.add_circle_outline_rounded,
                                    color: isDone
                                        ? HomeUi.emeraldDark
                                        : HomeUi.mutedText,
                                    size: 19,
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          slot.shortLabel,
                                          style: const TextStyle(
                                            color: HomeUi.mutedText,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          isDone
                                              ? '${opt.title} · ${opt.subtitle}'
                                              : 'Tap to log ${slot.shortLabel}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: isDone
                                                ? HomeUi.textPrimary
                                                : HomeUi.textSecondary,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    isDone
                                        ? (opt.isSkipped
                                            ? '0 kcal'
                                            : '~${opt.approxCalories} kcal')
                                        : 'Add',
                                    style: TextStyle(
                                      color: isDone
                                          ? HomeUi.amberAccent
                                          : HomeUi.emeraldDark,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 4. BMI & Weight Goal Snapshot
              _DayBmiCard(profile: profile),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatLine extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatLine({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(color: HomeUi.mutedText, fontSize: 12)),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _DayBalanceCard extends StatelessWidget {
  final DailyWeightBalance balance;
  const _DayBalanceCard({required this.balance});

  @override
  Widget build(BuildContext context) {
    final accent = _tierColor(balance.tier);
    final activeIdx = balance.tier.segmentIndex;
    final maxKcal = (balance.eatenCalories > balance.fullDayBurnCalories
            ? balance.eatenCalories
            : balance.fullDayBurnCalories)
        .clamp(1200, 4500);
    final eatenRatio = (balance.eatenCalories / maxKcal).clamp(0.0, 1.0);
    final burnedRatio = (balance.fullDayBurnCalories / maxKcal).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: HomeUi.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'CALORIE & WEIGHT BALANCE',
                style: TextStyle(
                  color: HomeUi.mutedText,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: HomeUi.subtleCardDecoration(
                  radius: 10,
                  color: accent.withOpacity(0.12),
                  borderColor: accent.withOpacity(0.35),
                ),
                child: Text(
                  balance.tier.label,
                  style: TextStyle(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(5, (index) {
              final isSelected = index == activeIdx;
              final segColor = switch (index) {
                0 => HomeUi.emeraldDark,
                1 => HomeUi.emeraldAccent,
                2 => HomeUi.textSecondary,
                3 => HomeUi.amberAccent,
                _ => HomeUi.coralAccent,
              };
              return Expanded(
                child: Container(
                  height: isSelected ? 7 : 5,
                  margin: EdgeInsets.only(right: index == 4 ? 0 : 6),
                  decoration: BoxDecoration(
                    color: isSelected ? segColor : segColor.withOpacity(0.22),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Text(
            balance.headline,
            style: const TextStyle(
              color: HomeUi.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          _BarRow(
            label: balance.extraSnackCalories > 0
                ? 'Eaten (Meals + ${balance.extraSnackCalories} snack)'
                : 'Eaten (Budget ${balance.dailyBudgetCalories} kcal)',
            value: '${balance.eatenCalories} kcal',
            ratio: eatenRatio,
            color: HomeUi.amberAccent,
          ),
          const SizedBox(height: 10),
          _BarRow(
            label:
                'Full-Day Burn (${balance.bmrCalories} BMR + ${balance.neatCalories} Move + ${balance.activeStepCalories} Steps)',
            value: '${balance.fullDayBurnCalories} kcal',
            ratio: burnedRatio,
            color: HomeUi.emeraldAccent,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Net Balance',
                style: TextStyle(color: HomeUi.mutedText, fontSize: 12),
              ),
              Text(
                '${balance.netCalories >= 0 ? '+' : ''}${balance.netCalories} kcal (${balance.estimatedWeightChangeGrams >= 0 ? '+' : ''}${balance.estimatedWeightChangeGrams.round()}g)',
                style: TextStyle(
                  color: accent,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BarRow extends StatelessWidget {
  final String label;
  final String value;
  final double ratio;
  final Color color;

  const _BarRow({
    required this.label,
    required this.value,
    required this.ratio,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(color: HomeUi.textSecondary, fontSize: 12),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value,
              style: const TextStyle(
                color: HomeUi.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: HomeUi.cardElevated,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

class _DayBmiCard extends StatelessWidget {
  final HealthProfile? profile;
  const _DayBmiCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    final p = profile;
    if (p == null || p.heightCm <= 0 || p.currentWeightKg <= 0) {
      return const SizedBox.shrink();
    }

    final bmi = ProfileHealthInsights.bmi(p.currentWeightKg, p.heightCm);
    final category = AdultBmiCategory.fromValue(bmi);
    final range = ProfileHealthInsights.healthyWeightRange(p.heightCm);

    return GestureDetector(
      onTap: () => context.push('/profile/bmi'),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: HomeUi.cardDecoration(),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: HomeUi.subtleCardDecoration(
                radius: 13,
                color: HomeUi.mintBg,
                borderColor: HomeUi.emeraldAccent.withOpacity(0.25),
              ),
              child: const Icon(Icons.monitor_weight_rounded,
                  color: HomeUi.emeraldDark, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'BMI ${bmi.toStringAsFixed(1)} · ${category.label}',
                    style: const TextStyle(
                      color: HomeUi.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Current ${p.currentWeightKg.toStringAsFixed(1)} kg • Target ${p.targetWeightKg.toStringAsFixed(1)} kg • Healthy ${range.min.round()}–${range.max.round()} kg',
                    style: const TextStyle(
                      color: HomeUi.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: HomeUi.mutedText),
          ],
        ),
      ),
    );
  }
}
