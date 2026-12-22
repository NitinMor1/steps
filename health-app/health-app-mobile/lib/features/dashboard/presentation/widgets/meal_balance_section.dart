import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/health_profile.dart';
import '../../../../core/models/meal_checkin.dart';
import '../../../../core/providers/meal_checkin_provider.dart';
import '../../../../core/services/notification_service.dart';

const _bgCanvas = Color(0xFF0C120E);
const _cardSurface = Color(0xFF141E18);
const _cardElevated = Color(0xFF1B2820);
const _borderSubtle = Color(0xFF233329);
const _lightPrimary = Color(0xFFF3F6F4);
const _lightSecondary = Color(0xFFA7B5AC);
const _mutedText = Color(0xFF7D8C83);
const _emeraldAccent = Color(0xFF2CE59B);
const _amberAccent = Color(0xFFF5A623);
const _coralAccent = Color(0xFFF87171);

Color _verdictColor(WeightVerdictTier tier) => switch (tier) {
      WeightVerdictTier.loss => _emeraldAccent,
      WeightVerdictTier.slightLoss => const Color(0xFF86EFAC),
      WeightVerdictTier.neutral => _lightSecondary,
      WeightVerdictTier.slightGain => _amberAccent,
      WeightVerdictTier.gain => _coralAccent,
    };

class MealBalanceSection extends ConsumerWidget {
  final HealthProfile? profile;
  final int todaySteps;
  final double activeCalories;

  const MealBalanceSection({
    super.key,
    required this.profile,
    required this.todaySteps,
    required this.activeCalories,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkinState = ref.watch(mealCheckinProvider);
    final notifier = ref.read(mealCheckinProvider.notifier);
    final balance = notifier.evaluateTodayBalance(
      profile: profile,
      todaySteps: todaySteps,
      activeCalories: activeCalories,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AajKaBalanceCard(balance: balance),
        const SizedBox(height: 14),
        _ManualCheckinActionCard(
          checkinState: checkinState,
          onLogTap: () => showManualMealCheckinModal(context, ref),
        ),
      ],
    );
  }
}

class _AajKaBalanceCard extends StatelessWidget {
  final DailyWeightBalance balance;
  const _AajKaBalanceCard({required this.balance});

  @override
  Widget build(BuildContext context) {
    final accent = _verdictColor(balance.tier);
    final activeIdx = balance.tier.segmentIndex;
    final maxKcal = (balance.eatenCalories > balance.burnedSoFarCalories
            ? balance.eatenCalories
            : balance.burnedSoFarCalories)
        .clamp(600, 4000);
    final eatenRatio = (balance.eatenCalories / maxKcal).clamp(0.0, 1.0);
    final burnedRatio =
        (balance.burnedSoFarCalories / maxKcal).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'AAJ KA BALANCE',
                style: TextStyle(
                  color: _mutedText,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent.withOpacity(0.35)),
                ),
                child: Text(
                  balance.tier.label,
                  style: TextStyle(
                    color: accent,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // 5-segment Loss -> Neutral -> Gain meter
          Row(
            children: List.generate(5, (index) {
              final isSelected = index == activeIdx;
              final segColor = switch (index) {
                0 => _emeraldAccent,
                1 => const Color(0xFF86EFAC),
                2 => _lightSecondary,
                3 => _amberAccent,
                _ => _coralAccent,
              };
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  height: isSelected ? 7 : 5,
                  margin: EdgeInsets.only(right: index == 4 ? 0 : 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? segColor
                        : segColor.withOpacity(0.24),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 6),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Loss', style: TextStyle(color: _mutedText, fontSize: 10.5)),
              Text('Neutral',
                  style: TextStyle(color: _mutedText, fontSize: 10.5)),
              Text('Gain', style: TextStyle(color: _mutedText, fontSize: 10.5)),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            balance.headline,
            style: const TextStyle(
              color: _lightPrimary,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          _KcalComparisonBar(
            label: 'Eaten (approx)',
            kcal: balance.eatenCalories,
            ratio: eatenRatio,
            barColor: balance.eatenCalories > balance.burnedSoFarCalories
                ? _amberAccent
                : _lightSecondary,
          ),
          const SizedBox(height: 10),
          _KcalComparisonBar(
            label: 'Burned (BMR + steps)',
            kcal: balance.burnedSoFarCalories,
            ratio: burnedRatio,
            barColor: _emeraldAccent,
          ),
        ],
      ),
    );
  }
}

class _KcalComparisonBar extends StatelessWidget {
  final String label;
  final int kcal;
  final double ratio;
  final Color barColor;

  const _KcalComparisonBar({
    required this.label,
    required this.kcal,
    required this.ratio,
    required this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(color: _lightSecondary, fontSize: 12),
            ),
            Text(
              '$kcal kcal',
              style: const TextStyle(
                color: _lightPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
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
            backgroundColor: _cardElevated,
            valueColor: AlwaysStoppedAnimation(barColor),
          ),
        ),
      ],
    );
  }
}

class _ManualCheckinActionCard extends StatelessWidget {
  final MealCheckinState checkinState;
  final VoidCallback onLogTap;

  const _ManualCheckinActionCard({
    required this.checkinState,
    required this.onLogTap,
  });

  @override
  Widget build(BuildContext context) {
    final logged = checkinState.loggedCount;
    final eaten = checkinState.todayEatenCalories;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _emeraldAccent.withOpacity(0.14),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.restaurant_menu_rounded,
              color: _emeraldAccent,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Daily Meal Check-in',
                  style: TextStyle(
                    color: _lightPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  logged > 0
                      ? '$logged/4 logged today • $eaten kcal'
                      : 'Notification se ya manually log karo',
                  style: const TextStyle(
                    color: _lightSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () async {
              HapticFeedback.selectionClick();
              final nextSlot = MealSlot.values.firstWhere(
                (s) => !checkinState.todaySelections.containsKey(s),
                orElse: () => MealSlot.breakfast,
              );
              await NotificationService().triggerMealReminderNotification(
                nextSlot,
                delaySeconds: 5,
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '${nextSlot.shortLabel} notification 5s mein aayegi — app minimize/close karke try karo!',
                    ),
                    duration: const Duration(seconds: 4),
                  ),
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              decoration: BoxDecoration(
                color: _cardElevated,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: _borderSubtle),
              ),
              child: const Icon(
                Icons.notifications_active_outlined,
                color: _lightSecondary,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: _emeraldAccent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                HapticFeedback.selectionClick();
                onLogTap();
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                child: Text(
                  'Log Meal',
                  style: TextStyle(
                    color: Color(0xFF071A10),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showManualMealCheckinModal(
  BuildContext context,
  WidgetRef ref, {
  String? dateKey,
  MealSlot initialSlot = MealSlot.breakfast,
}) async {
  var activeSlot = initialSlot;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: _cardSurface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (sheetCtx) {
      return Consumer(
        builder: (consumerCtx, modalRef, _) {
          return StatefulBuilder(
            builder: (ctx, setModalState) {
              final state = modalRef.watch(mealCheckinProvider);
          final selections = dateKey != null
              ? state.selectionsForDate(dateKey)
              : state.todaySelections;
          final currentId = selections[activeSlot];
          final options = MealCheckinCatalog.optionsFor(activeSlot);

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _borderSubtle,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'MANUAL CHECK-IN',
                    style: TextStyle(
                      color: _mutedText,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    activeSlot.promptTitle,
                    style: const TextStyle(
                      color: _lightPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: MealSlot.values.map((slot) {
                        final isActive = slot == activeSlot;
                        final isLogged = selections.containsKey(slot);
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setModalState(() => activeSlot = slot);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: isActive ? _emeraldAccent : _bgCanvas,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isActive
                                      ? _emeraldAccent
                                      : (isLogged
                                          ? _emeraldAccent.withOpacity(0.5)
                                          : _borderSubtle),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isLogged) ...[
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 14,
                                      color: isActive
                                          ? const Color(0xFF071A10)
                                          : _emeraldAccent,
                                    ),
                                    const SizedBox(width: 5),
                                  ],
                                  Text(
                                    slot.shortLabel,
                                    style: TextStyle(
                                      color: isActive
                                          ? const Color(0xFF071A10)
                                          : _lightPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...options.map((opt) {
                    final isSelected = currentId == opt.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () async {
                            HapticFeedback.mediumImpact();
                            await modalRef
                                .read(mealCheckinProvider.notifier)
                                .selectOption(activeSlot, opt, dateKey: dateKey);
                            if (ctx.mounted) {
                              setModalState(() {});
                            }
                          },
                          child: Ink(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected ? _cardElevated : _bgCanvas,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected
                                    ? _emeraldAccent.withOpacity(0.85)
                                    : _borderSubtle,
                                width: isSelected ? 1.4 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  opt.icon,
                                  color: isSelected
                                      ? _emeraldAccent
                                      : _lightSecondary,
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        opt.title,
                                        style: const TextStyle(
                                          color: _lightPrimary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        opt.subtitle,
                                        style: const TextStyle(
                                          color: _mutedText,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  opt.isSkipped ? '0' : '~${opt.approxCalories} kcal',
                                  style: TextStyle(
                                    color: opt.isSkipped
                                        ? _mutedText
                                        : _amberAccent,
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
          );
        },
          );
        },
      );
    },
  );
}

Future<void> showMealCheckinSheet(
  BuildContext context,
  WidgetRef ref,
  MealSlot slot, {
  String? dateKey,
}) async {
  final options = MealCheckinCatalog.optionsFor(slot);
  final checkinState = ref.read(mealCheckinProvider);
  final currentId = dateKey != null
      ? checkinState.selectionsForDate(dateKey)[slot]
      : checkinState.todaySelections[slot];

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: _cardSurface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (sheetCtx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _borderSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CHECK-IN',
                          style: TextStyle(
                            color: _mutedText,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          slot.promptTitle,
                          style: const TextStyle(
                            color: _lightPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Text(
                    'Approx kcal',
                    style: TextStyle(color: _mutedText, fontSize: 11.5),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...options.map((opt) {
                final isSelected = currentId == opt.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () async {
                        HapticFeedback.mediumImpact();
                        await ref
                            .read(mealCheckinProvider.notifier)
                            .selectOption(slot, opt, dateKey: dateKey);
                        if (sheetCtx.mounted) {
                          Navigator.of(sheetCtx).pop();
                        }
                      },
                      child: Ink(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected ? _cardElevated : _bgCanvas,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isSelected
                                ? _emeraldAccent.withOpacity(0.85)
                                : _borderSubtle,
                            width: isSelected ? 1.4 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? _emeraldAccent.withOpacity(0.18)
                                    : _cardSurface,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                opt.icon,
                                color: isSelected
                                    ? _emeraldAccent
                                    : _lightSecondary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    opt.title,
                                    style: const TextStyle(
                                      color: _lightPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    opt.subtitle,
                                    style: const TextStyle(
                                      color: _mutedText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _cardSurface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: _borderSubtle),
                              ),
                              child: Text(
                                opt.isSkipped
                                    ? '0'
                                    : '~${opt.approxCalories}',
                                style: TextStyle(
                                  color: opt.isSkipped
                                      ? _mutedText
                                      : _amberAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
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
      );
    },
  );
}
