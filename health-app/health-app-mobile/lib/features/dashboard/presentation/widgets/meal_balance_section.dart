import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/health_profile.dart';
import '../../../../core/models/meal_checkin.dart';
import '../../../../core/providers/meal_checkin_provider.dart';
import '../../../../core/services/meal_checkin_repository.dart';
import '../../../../core/services/notification_service.dart';

const _bgCanvas = Color(0xFF0A1014);
const _cardSurface = Color(0xFF131C24);
const _cardElevated = Color(0xFF1A2631);
const _borderSubtle = Color(0xFF23313D);
const _lightPrimary = Color(0xFFF8FAFC);
const _lightSecondary = Color(0xFF94A3B8);
const _mutedText = Color(0xFF7A8B99);
const _emeraldAccent = Color(0xFF2CE59B);
const _amberAccent = Color(0xFFF5A623);

// Light Home Card Palette (matching screenshot)
const _homeCardSurface = Color(0xFFFFFFFF);
const _homeCardSubtleBg = Color(0xFFF4F7FA);
const _homeBorderSubtle = Color(0xFFE6ECF2);
const _homeTextPrimary = Color(0xFF142033);
const _homeTextSecondary = Color(0xFF475569);
const _homeTealAccent = Color(0xFF0D9488);
const _homeEmeraldAccent = Color(0xFF10B981);
const _homeEmeraldDark = Color(0xFF059669);
const _homeMintBg = Color(0xFFE6F7EE);
const _homeAmberAccent = Color(0xFFF97316);
const _homeCoralAccent = Color(0xFFEF4444);

String _formatKcal(int value) => value.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );

Color _verdictColor(WeightVerdictTier tier) => switch (tier) {
      WeightVerdictTier.loss => _homeEmeraldDark,
      WeightVerdictTier.slightLoss => _homeEmeraldAccent,
      WeightVerdictTier.neutral => _homeEmeraldDark,
      WeightVerdictTier.slightGain => _homeAmberAccent,
      WeightVerdictTier.gain => _homeCoralAccent,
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
    ref.watch(mealCheckinProvider);
    final notifier = ref.read(mealCheckinProvider.notifier);
    final balance = notifier.evaluateTodayBalance(
      profile: profile,
      todaySteps: todaySteps,
      activeCalories: activeCalories,
    );

    return _AajKaBalanceCard(balance: balance);
  }
}

class _AajKaBalanceCard extends StatelessWidget {
  final DailyWeightBalance balance;
  const _AajKaBalanceCard({required this.balance});

  @override
  Widget build(BuildContext context) {
    final accent = _verdictColor(balance.tier);
    final net = balance.netCalories;
    final indicatorPos = switch (balance.tier) {
      WeightVerdictTier.loss => 0.14,
      WeightVerdictTier.slightLoss => 0.32,
      WeightVerdictTier.neutral => 0.50,
      WeightVerdictTier.slightGain => 0.72,
      WeightVerdictTier.gain => 0.88,
    };
    final weeklyAvgNet = balance.weeklyAvgNetCalories ?? net;
    final stepsToBalance = balance.extraStepsNeeded;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: _homeCardSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.9)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.06),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.balance_rounded,
                color: _homeTealAccent,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
                'AAJ KA BALANCE',
                style: TextStyle(
                  color: _homeTextPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _homeMintBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: accent,
                      size: 14,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      balance.tier == WeightVerdictTier.neutral
                          ? 'Healthy Balance'
                          : balance.tier.label,
                      style: const TextStyle(
                        color: Color(0xFF065F46),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Realistic 3D continuous gradient spectrum bar (Loss -> Neutral -> Gain)
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.1, end: indicatorPos),
                duration: const Duration(milliseconds: 950),
                curve: Curves.easeOutCubic,
                builder: (context, animPos, _) {
                  const thumbW = 9.0;
                  final thumbLeft =
                      (w * animPos - thumbW / 2).clamp(0.0, w - thumbW);
                  return SizedBox(
                    height: 24,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        // Full-width spectrum gradient (Loss -> Neutral -> Gain)
                        Container(
                          height: 12,
                          width: w,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFF97316), // Loss (Orange)
                                Color(0xFFFACC15), // Slight Loss (Yellow)
                                Color(0xFF10B981), // Neutral / Healthy (Emerald)
                                Color(0xFFF59E0B), // Slight Gain (Amber)
                                Color(0xFFEF4444), // Gain (Coral Red)
                              ],
                              stops: [0.0, 0.25, 0.50, 0.76, 1.0],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withOpacity(0.20),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Stack(
                              children: [
                                // Top specular highlight
                                Positioned(
                                  top: 0,
                                  left: 0,
                                  right: 0,
                                  height: 5,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.white.withOpacity(0.36),
                                          Colors.white.withOpacity(0.0),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                // Subtle calibrated zone ticks
                                for (final t in const [0.25, 0.50, 0.75])
                                  Positioned(
                                    left: w * t,
                                    top: 2,
                                    bottom: 2,
                                    child: Container(
                                      width: 1,
                                      color: Colors.white.withOpacity(0.30),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        // Tactile 3D white ceramic thumb indicator
                        Positioned(
                          left: thumbLeft,
                          child: Container(
                            width: thumbW,
                            height: 22,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4.5),
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xFFFFFFFF),
                                  Color(0xFFF1F5F9),
                                ],
                              ),
                              border: Border.all(
                                color: const Color(0xFFCBD5E1).withOpacity(0.7),
                                width: 0.7,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.20),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 2,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Container(
                                width: 2.2,
                                height: 8,
                                decoration: BoxDecoration(
                                  color:
                                      const Color(0xFF94A3B8).withOpacity(0.35),
                                  borderRadius: BorderRadius.circular(1.5),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 6),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Loss',
                  style: TextStyle(
                      color: _homeTextSecondary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500)),
              Text('Neutral',
                  style: TextStyle(
                      color: _homeTextSecondary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500)),
              Text('Gain',
                  style: TextStyle(
                      color: _homeTextSecondary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 16),
          // 3-column Eaten | Burn | Balance row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.restaurant_rounded,
                            color: _homeTealAccent, size: 16),
                        SizedBox(width: 6),
                        Text(
                          'Eaten',
                          style: TextStyle(
                            color: _homeTextSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${_formatKcal(balance.eatenCalories)} kcal',
                      style: const TextStyle(
                        color: _homeTextPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 40,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: _homeBorderSubtle,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.local_fire_department_rounded,
                            color: _homeAmberAccent, size: 16),
                        SizedBox(width: 6),
                        Text(
                          'Burn',
                          style: TextStyle(
                            color: _homeTextSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${_formatKcal(balance.fullDayBurnCalories)} kcal',
                      style: const TextStyle(
                        color: _homeTextPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F6EC),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Balance',
                      style: TextStyle(
                        color: _homeTextPrimary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${net >= 0 ? '+' : ''}${_formatKcal(net)} kcal',
                      style: TextStyle(
                        color: net <= 0
                            ? const Color(0xFFEA580C)
                            : _homeCoralAccent,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // 7-Day Avg Net & Steps to balance sub-card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: _homeCardSubtleBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.bar_chart_rounded,
                        color: _homeTealAccent,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '7-Day Avg Net',
                              style: TextStyle(
                                color: _homeTextSecondary,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '${weeklyAvgNet >= 0 ? '+' : ''}$weeklyAvgNet kcal/day',
                              style: const TextStyle(
                                color: _homeTextPrimary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 30,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  color: _homeBorderSubtle,
                ),
                Expanded(
                  child: Row(
                    children: [
                      CustomPaint(
                        size: const Size(22, 16),
                        painter: _MiniSneakerPainter(),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '+${_formatKcal(stepsToBalance > 0 ? stepsToBalance : 2500)} steps',
                              style: const TextStyle(
                                color: _homeTextPrimary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 1),
                            const Text(
                              'to balance',
                              style: TextStyle(
                                color: _homeTextSecondary,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniSneakerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shoePath = Path()
      ..moveTo(w * 0.10, h * 0.74)
      ..lineTo(w * 0.14, h * 0.34)
      ..quadraticBezierTo(w * 0.28, h * 0.42, w * 0.42, h * 0.20)
      ..lineTo(w * 0.56, h * 0.38)
      ..quadraticBezierTo(w * 0.78, h * 0.45, w * 0.92, h * 0.60)
      ..quadraticBezierTo(w * 0.96, h * 0.74, w * 0.88, h * 0.80)
      ..lineTo(w * 0.12, h * 0.80)
      ..close();

    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0D9488), Color(0xFF10B981)],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    canvas.drawPath(shoePath, paint);
    canvas.drawLine(
      Offset(w * 0.10, h * 0.90),
      Offset(w * 0.90, h * 0.90),
      Paint()
        ..color = _homeTealAccent.withOpacity(0.85)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class MealCheckinCard extends ConsumerWidget {
  const MealCheckinCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkinState = ref.watch(mealCheckinProvider);
    final logged = checkinState.loggedCount;
    final eaten = checkinState.todayEatenCalories;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: _homeCardSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.9)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.06),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFF1F5F9),
              border: Border.all(
                color: const Color(0xFFE2E8F0),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/salad_bowl.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Meal Check-in',
                  style: TextStyle(
                    color: _homeTextPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  logged > 0
                      ? '$logged/4 logged today • ${_formatKcal(eaten)} kcal'
                      : '0/4 logged today • Tap to log',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _homeTextSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
                Material(
                  color: const Color(0xFF8EF0A7),
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      showManualMealCheckinModal(context, ref);
                    },
                    child: const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 15, vertical: 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Log Meal',
                            style: TextStyle(
                              color: Color(0xFF0F291E),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 6),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: Color(0xFF0F291E),
                            size: 15,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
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
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: _homeCardSubtleBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _homeBorderSubtle),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: _homeTextPrimary,
                    size: 22,
                  ),
                ),
                if (logged < 4)
                  Positioned(
                    top: 9,
                    right: 10,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _homeCardSubtleBg,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
              ],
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
          final targetDate = dateKey ?? MealCheckinRepository.todayKey();
          final selections = state.selectionsForDate(targetDate);
          final currentId = selections[activeSlot];
          final currentPortion = state.portionForDate(targetDate, activeSlot);
          final extraSnacks = state.extraCaloriesForDate(targetDate);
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
                                  opt.isSkipped
                                      ? '0'
                                      : '~${(opt.approxCalories * currentPortion).round()} kcal',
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
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text(
                        'Portion:',
                        style: TextStyle(
                          color: _mutedText,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      for (final p in const [
                        (label: 'Small 0.8×', val: 0.8),
                        (label: 'Normal 1×', val: 1.0),
                        (label: 'Large 1.25×', val: 1.25),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: GestureDetector(
                            onTap: () async {
                              HapticFeedback.selectionClick();
                              await modalRef
                                  .read(mealCheckinProvider.notifier)
                                  .setPortion(activeSlot, p.val, dateKey: targetDate);
                              if (ctx.mounted) setModalState(() {});
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(
                                color: (currentPortion - p.val).abs() < 0.05
                                    ? _emeraldAccent.withOpacity(0.18)
                                    : _bgCanvas,
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(
                                  color: (currentPortion - p.val).abs() < 0.05
                                      ? _emeraldAccent
                                      : _borderSubtle,
                                ),
                              ),
                              child: Text(
                                p.label,
                                style: TextStyle(
                                  color: (currentPortion - p.val).abs() < 0.05
                                      ? _emeraldAccent
                                      : _lightSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: _bgCanvas,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Extra Snacks / Drinks',
                                style: TextStyle(
                                  color: _lightPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                extraSnacks > 0
                                    ? '+$extraSnacks kcal added today'
                                    : 'Fruits, sweets, cold drinks etc.',
                                style: const TextStyle(
                                  color: _mutedText,
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        for (final kcal in const [100, 200])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: GestureDetector(
                              onTap: () async {
                                HapticFeedback.selectionClick();
                                await modalRef
                                    .read(mealCheckinProvider.notifier)
                                    .addExtraCalories(kcal, dateKey: targetDate);
                                if (ctx.mounted) setModalState(() {});
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 5),
                                decoration: BoxDecoration(
                                  color: _cardElevated,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: _borderSubtle),
                                ),
                                child: Text(
                                  '+$kcal',
                                  style: const TextStyle(
                                    color: _amberAccent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (extraSnacks > 0)
                          GestureDetector(
                            onTap: () async {
                              await modalRef
                                  .read(mealCheckinProvider.notifier)
                                  .resetExtraCalories(dateKey: targetDate);
                              if (ctx.mounted) setModalState(() {});
                            },
                            child: const Icon(Icons.close_rounded,
                                color: _mutedText, size: 18),
                          ),
                      ],
                    ),
                  ),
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
