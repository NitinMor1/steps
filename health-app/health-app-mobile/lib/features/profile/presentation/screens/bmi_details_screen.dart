import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/home_ui.dart';
import '../../../../core/models/health_profile.dart';
import '../../../../core/providers/health_profile_provider.dart';
import '../../../../core/services/health_calculator.dart';
import '../../../../core/services/profile_health_insights.dart';

String _formatSteps(int value) => value.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );

enum _ChartMetric { weight, bmi, steps, calories, distance }

enum _ChartRange { week, month, year }

class BmiDetailsScreen extends ConsumerStatefulWidget {
  const BmiDetailsScreen({super.key});

  @override
  ConsumerState<BmiDetailsScreen> createState() => _BmiDetailsScreenState();
}

class _BmiDetailsScreenState extends ConsumerState<BmiDetailsScreen> {
  _ChartMetric _metric = _ChartMetric.weight;
  _ChartRange _range = _ChartRange.month;

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(healthProfileProvider);
    final weightsAsync = ref.watch(weightHistoryProvider);
    final days = switch (_range) {
      _ChartRange.week => 7,
      _ChartRange.month => 30,
      _ChartRange.year => 365
    };
    final activityAsync = ref.watch(activityHistoryProvider(days));

    return Scaffold(
      backgroundColor: HomeUi.bgCanvas,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: HomeUi.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: const Text('BMI & health insights',
              style: TextStyle(fontWeight: FontWeight.w700))),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: HomeUi.emeraldDark,
        foregroundColor: Colors.white,
        onPressed: () => _showAddWeight(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add weight'),
      ),
      body: HomeBackdrop(
        child: SafeArea(
          child: profileAsync.when(
            loading: () => const Center(
                child: CircularProgressIndicator(color: HomeUi.emeraldDark)),
            error: (error, _) => const Center(
                child: Text('Could not load your health profile.',
                    style: TextStyle(color: HomeUi.textSecondary))),
            data: (profile) {
              final bmi = ProfileHealthInsights.bmi(
                  profile.currentWeightKg, profile.heightCm);
              final adult = (profile.age ?? 0) >= 20;
              final weights =
                  weightsAsync.valueOrNull ?? const <WeightRecord>[];
              final activity =
                  activityAsync.valueOrNull ?? const <ActivityDay>[];
              final averageSteps = activity.isEmpty
                  ? 0
                  : (activity.fold<int>(0, (sum, day) => sum + day.steps) /
                          activity.length)
                      .round();
              return RefreshIndicator(
                color: HomeUi.emeraldDark,
                onRefresh: () async {
                  ref.invalidate(healthProfileProvider);
                  ref.invalidate(weightHistoryProvider);
                  ref.invalidate(activityHistoryProvider(days));
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 112),
                  children: [
                    if (adult) ...[
                      _CurrentBmiCard(
                          bmi: bmi,
                          category: AdultBmiCategory.fromValue(bmi),
                          age: profile.age ?? 20),
                      const SizedBox(height: 16),
                      _BmiMeter(
                          bmi: bmi,
                          onCategoryTap: (category) =>
                              _showCategory(context, category)),
                    ] else ...[
                      _PediatricBmiNotice(bmi: bmi, profile: profile),
                    ],
                    const SizedBox(height: 18),
                    if (adult) _PersonalDetailsCard(profile: profile, bmi: bmi),
                    const SizedBox(height: 18),
                    _NextGenHealthInsightsCard(
                      profile: profile,
                      bmi: bmi,
                      averageSteps: averageSteps,
                      weights: weights,
                    ),
                    const SizedBox(height: 18),
                    _FitnessPlanCard(
                        profile: profile,
                        averageSteps: averageSteps,
                        weights: weights),
                    const SizedBox(height: 18),
                    _ProgressChartCard(
                      metric: _metric,
                      range: _range,
                      weights: weights,
                      activity: activity,
                      heightCm: profile.heightCm,
                      loading:
                          weightsAsync.isLoading || activityAsync.isLoading,
                      onMetricChanged: (value) =>
                          setState(() => _metric = value),
                      onRangeChanged: (value) => setState(() => _range = value),
                    ),
                    const SizedBox(height: 16),
                    const _HealthDisclaimer(),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _showCategory(BuildContext context, AdultBmiCategory category) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: HomeUi.cardSurface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 34),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                  child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                          color: HomeUi.cardBorder,
                          borderRadius: BorderRadius.circular(9)))),
              const SizedBox(height: 22),
              Text(category.label,
                  style: const TextStyle(
                      color: HomeUi.textPrimary,
                      fontSize: 21,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('Adult BMI range: ${category.rangeLabel}',
                  style: const TextStyle(
                      color: HomeUi.emeraldDark,
                      fontWeight: FontWeight.w600,
                      fontSize: 13)),
              const SizedBox(height: 16),
              Text(category.meaning,
                  style: const TextStyle(
                      color: HomeUi.textSecondary, fontSize: 14, height: 1.45)),
              const SizedBox(height: 14),
              const Text('A helpful next step',
                  style: TextStyle(
                      color: HomeUi.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14)),
              const SizedBox(height: 6),
              Text(category.nextStep,
                  style: const TextStyle(
                      color: HomeUi.mutedText, fontSize: 13, height: 1.4)),
            ]),
      ),
    );
  }

  Future<void> _showAddWeight(BuildContext context) async {
    final weightController = TextEditingController(
        text: ref
            .read(healthProfileProvider)
            .valueOrNull
            ?.currentWeightKg
            .toStringAsFixed(1));
    final bodyFatController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final result =
        await showModalBottomSheet<({double weight, double? bodyFat})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HomeUi.cardSurface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
            22, 22, 22, MediaQuery.of(context).viewInsets.bottom + 26),
        child: Form(
          key: formKey,
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Log your weight',
                    style: TextStyle(
                        color: HomeUi.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text(
                    'The entry will update your profile BMI and progress charts.',
                    style: TextStyle(color: HomeUi.mutedText, fontSize: 12)),
                const SizedBox(height: 18),
                _numberField(weightController, 'Weight (kg)',
                    requiredField: true, min: 20, max: 500),
                const SizedBox(height: 12),
                _numberField(bodyFatController, 'Body fat % (optional)',
                    min: 2, max: 75),
                const SizedBox(height: 18),
                SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                        onPressed: () {
                          if (!formKey.currentState!.validate()) return;
                          Navigator.pop(context, (
                            weight: double.parse(weightController.text),
                            bodyFat: double.tryParse(bodyFatController.text)
                          ));
                        },
                        style: FilledButton.styleFrom(
                            backgroundColor: HomeUi.emeraldDark,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16))),
                        child: const Text('Save weight',
                            style: TextStyle(fontWeight: FontWeight.w700)))),
              ]),
        ),
      ),
    );
    weightController.dispose();
    bodyFatController.dispose();
    if (result == null || !mounted) return;
    try {
      final synced = await ref
          .read(healthProfileProvider.notifier)
          .addWeightRecord(
              weightKg: result.weight, bodyFatPercent: result.bodyFat);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(synced
              ? 'Weight record saved.'
              : 'Saved on this device. Cloud sync is unavailable.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Saved on this device. Cloud sync is unavailable.')));
    }
  }
}

Widget _numberField(TextEditingController controller, String label,
        {bool requiredField = false, double min = 0, double max = 500}) =>
    TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(color: HomeUi.textPrimary),
      decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: HomeUi.mutedText),
          filled: true,
          fillColor: HomeUi.cardElevated,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(color: HomeUi.cardBorder)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide:
                  const BorderSide(color: HomeUi.emeraldDark, width: 1.5))),
      validator: (text) {
        if ((text ?? '').trim().isEmpty)
          return requiredField ? 'Enter a value' : null;
        final value = double.tryParse(text!.trim());
        if (value == null || value < min || value > max)
          return 'Enter a value from $min to $max';
        return null;
      },
    );

class _CurrentBmiCard extends StatelessWidget {
  final double bmi;
  final AdultBmiCategory category;
  final int age;
  const _CurrentBmiCard(
      {required this.bmi, required this.category, required this.age});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(22),
        decoration: HomeUi.cardDecoration(radius: 24),
        child: Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                const Text('YOUR CURRENT BMI',
                    style: TextStyle(
                        color: HomeUi.emeraldDark,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1)),
                const SizedBox(height: 6),
                Text(bmi.toStringAsFixed(1),
                    style: const TextStyle(
                        color: HomeUi.textPrimary,
                        fontSize: 46,
                        fontWeight: FontWeight.w700,
                        height: 1)),
                const SizedBox(height: 8),
                Text(category.label,
                    style: const TextStyle(
                        color: HomeUi.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text('Adult reference · age $age',
                    style:
                        const TextStyle(color: HomeUi.mutedText, fontSize: 11))
              ])),
          Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                  color: HomeUi.mintBg,
                  borderRadius: BorderRadius.circular(19)),
              child: const Icon(Icons.monitor_weight_outlined,
                  color: HomeUi.emeraldDark, size: 29)),
        ]),
      );
}

class _BmiMeter extends StatelessWidget {
  final double bmi;
  final ValueChanged<AdultBmiCategory> onCategoryTap;
  const _BmiMeter({required this.bmi, required this.onCategoryTap});

  @override
  Widget build(BuildContext context) {
    const min = 12.0;
    const max = 45.0;
    final ratio = ((bmi - min) / (max - min)).clamp(0.0, 1.0);
    const colors = [
      HomeUi.skyAccent,
      HomeUi.emeraldAccent,
      Color(0xFFF59E0B),
      HomeUi.amberAccent,
      HomeUi.coralAccent,
      Color(0xFFDB2777),
    ];
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: HomeUi.cardDecoration(radius: 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Adult BMI scale',
            style: TextStyle(
                color: HomeUi.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 5),
        const Text('Tap a range to see what it means.',
            style: TextStyle(color: HomeUi.mutedText, fontSize: 11)),
        const SizedBox(height: 18),
        SizedBox(
          height: 30,
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Row(
                    children: List.generate(
                      colors.length,
                      (index) => Expanded(
                        flex: const [7, 7, 5, 5, 5, 5][index],
                        child: Container(
                          color: colors[index],
                          margin: EdgeInsets.only(right: index == 5 ? 0 : 2),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: (constraints.maxWidth * ratio - 10)
                      .clamp(0.0, constraints.maxWidth - 20),
                  top: -8,
                  child: Column(
                    children: [
                      Container(
                        width: 20,
                        height: 34,
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: HomeUi.textPrimary, width: 2)),
                        child: const Icon(Icons.arrow_drop_down_rounded,
                            color: HomeUi.textPrimary, size: 17),
                      ),
                      Container(width: 2, height: 7, color: HomeUi.textPrimary),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 13),
        Wrap(
            spacing: 7,
            runSpacing: 8,
            children: List.generate(AdultBmiCategory.values.length, (index) {
              final category = AdultBmiCategory.values[index];
              final selected = category == AdultBmiCategory.fromValue(bmi);
              return InkWell(
                onTap: () => onCategoryTap(category),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                    decoration: BoxDecoration(
                        color: selected
                            ? colors[index].withOpacity(0.14)
                            : HomeUi.cardElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: selected
                                ? colors[index].withOpacity(0.55)
                                : HomeUi.cardBorder)),
                    child: Text(category.label,
                        style: TextStyle(
                            color: selected
                                ? colors[index]
                                : HomeUi.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w600))),
              );
            })),
      ]),
    );
  }
}

class _PediatricBmiNotice extends StatelessWidget {
  final double bmi;
  final HealthProfile profile;
  const _PediatricBmiNotice({required this.bmi, required this.profile});
  @override
  Widget build(BuildContext context) => FutureBuilder<PediatricBmiResult?>(
        future: ProfileHealthInsights.pediatricBmiForAge(bmi, profile),
        builder: (context, snapshot) {
          final result = snapshot.data;
          final ageMonths = result?.ageMonths;
          final ageText =
              profile.age == null ? 'age not set' : '${profile.age} years';
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: HomeUi.cardDecoration(radius: 22),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.health_and_safety_outlined,
                  color: HomeUi.emeraldDark, size: 25),
              const SizedBox(height: 12),
              const Text('BMI-for-age assessment',
                  style: TextStyle(
                      color: HomeUi.textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text('BMI ${bmi.toStringAsFixed(1)} · $ageText',
                  style: const TextStyle(
                      color: HomeUi.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Center(
                    child: Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                            color: HomeUi.emeraldDark, strokeWidth: 2)))
              else if (result != null) ...[
                Text('${result.percentile.toStringAsFixed(1)}th percentile',
                    style: const TextStyle(
                        color: HomeUi.textPrimary,
                        fontSize: 27,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('${result.category.label} · ${result.category.rangeLabel}',
                    style: const TextStyle(
                        color: HomeUi.emeraldDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Text(
                    'WHO BMI-for-age reference · ${(ageMonths! / 12).toStringAsFixed(1)} years · ${profile.gender.name}',
                    style:
                        const TextStyle(color: HomeUi.mutedText, fontSize: 10)),
              ] else
                Text(
                  profile.gender == UserGender.other
                      ? 'BMI-for-age references use sex-specific growth curves. This app does not infer a curve for this profile; please review the result with a pediatric healthcare professional.'
                      : 'WHO BMI-for-age percentiles are available for ages 5–19. Adult BMI cutoffs are not appropriate here. Please review this result with a pediatric healthcare professional.',
                  style: const TextStyle(
                      color: HomeUi.textSecondary, fontSize: 13, height: 1.45),
                ),
              const SizedBox(height: 10),
              const Text(
                  'Growth patterns should be interpreted by a pediatric healthcare professional.',
                  style: TextStyle(
                      color: HomeUi.mutedText, fontSize: 11, height: 1.4)),
            ]),
          );
        },
      );
}

class _NextGenHealthInsightsCard extends StatefulWidget {
  final HealthProfile profile;
  final double bmi;
  final int averageSteps;
  final List<WeightRecord> weights;
  const _NextGenHealthInsightsCard({
    required this.profile,
    required this.bmi,
    required this.averageSteps,
    required this.weights,
  });

  @override
  State<_NextGenHealthInsightsCard> createState() =>
      _NextGenHealthInsightsCardState();
}

class _NextGenHealthInsightsCardState
    extends State<_NextGenHealthInsightsCard> {
  late double _simulatedWeight;

  @override
  void initState() {
    super.initState();
    _simulatedWeight = widget.profile.currentWeightKg;
  }

  @override
  void didUpdateWidget(covariant _NextGenHealthInsightsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.currentWeightKg != widget.profile.currentWeightKg) {
      _simulatedWeight = widget.profile.currentWeightKg;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final age = p.age ?? 25;
    final bmrBase = 10 * p.currentWeightKg + 6.25 * p.heightCm - 5 * age;
    final bmr = p.gender == UserGender.female ? bmrBase - 161 : bmrBase + 5;
    final activityFactor = switch (p.activityLevel) {
      ActivityLevel.sedentary => 1.2,
      ActivityLevel.lightlyActive => 1.375,
      ActivityLevel.moderatelyActive => 1.55,
      ActivityLevel.veryActive => 1.725,
    };
    final tdee = (bmr * activityFactor).round();
    final deltaKg = p.currentWeightKg - p.targetWeightKg;
    final recommendedCalories = deltaKg > 0.5
        ? (tdee - 350).clamp(1200, 4000)
        : deltaKg < -0.5
            ? (tdee + 300).clamp(1200, 4500)
            : tdee;
    final hydrationLiters = ((p.currentWeightKg * 0.033)).toStringAsFixed(1);
    final weeksToGoal = (deltaKg.abs() / 0.5).ceil();

    final simBmi = p.heightCm > 0
        ? _simulatedWeight / ((p.heightCm / 100) * (p.heightCm / 100))
        : 0.0;
    final simCategory = AdultBmiCategory.fromValue(simBmi);

    final String trendText;
    if (widget.weights.length >= 2) {
      final change =
          widget.weights.last.weightKg - widget.weights.first.weightKg;
      final sign = change >= 0 ? '+' : '';
      trendText = '$sign${change.toStringAsFixed(1)} kg logged trend';
    } else {
      trendText = 'Log 2+ weigh-ins to unlock trend';
    }

    final double? waistRatio =
        p.waistCm != null && p.heightCm > 0 ? p.waistCm! / p.heightCm : null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: HomeUi.cardDecoration(radius: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: HomeUi.mintBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.auto_awesome_rounded,
                    color: HomeUi.emeraldDark, size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Next-gen health insights',
                        style: TextStyle(
                            color: HomeUi.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700)),
                    SizedBox(height: 2),
                    Text('Dynamic metabolic & trajectory intelligence',
                        style:
                            TextStyle(color: HomeUi.mutedText, fontSize: 11.5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _InsightMetricTile(
                  label: 'DAILY ENERGY',
                  value: '$recommendedCalories kcal',
                  sub: 'TDEE $tdee kcal',
                  tint: HomeUi.amberAccent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InsightMetricTile(
                  label: 'HYDRATION',
                  value: '$hydrationLiters L/day',
                  sub: 'Based on weight',
                  tint: HomeUi.skyAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _InsightMetricTile(
                  label: 'GOAL ETA',
                  value: deltaKg.abs() < 0.4
                      ? 'At target!'
                      : '~$weeksToGoal wks',
                  sub: deltaKg.abs() < 0.4
                      ? 'Maintain pace'
                      : '${deltaKg.abs().toStringAsFixed(1)} kg to goal',
                  tint: HomeUi.emeraldDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InsightMetricTile(
                  label: waistRatio != null ? 'WAIST / HEIGHT' : 'ACTIVITY',
                  value: waistRatio != null
                      ? waistRatio.toStringAsFixed(2)
                      : '${_formatSteps(widget.averageSteps)}/d',
                  sub: waistRatio != null
                      ? (waistRatio < 0.5 ? 'Optimal (<0.50)' : 'Focus zone')
                      : trendText,
                  tint: HomeUi.tealAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: HomeUi.subtleCardDecoration(radius: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('Interactive BMI simulator',
                        style: TextStyle(
                            color: HomeUi.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text(
                      '${_simulatedWeight.toStringAsFixed(1)} kg → BMI ${simBmi.toStringAsFixed(1)}',
                      style: const TextStyle(
                          color: HomeUi.emeraldDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Projected category: ${simCategory.label}',
                  style:
                      const TextStyle(color: HomeUi.mutedText, fontSize: 11),
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: HomeUi.emeraldDark,
                    inactiveTrackColor: HomeUi.cardBorder,
                    thumbColor: HomeUi.emeraldDark,
                    trackHeight: 4,
                  ),
                  child: Slider(
                    value: _simulatedWeight.clamp(35, 180),
                    min: 35,
                    max: 180,
                    onChanged: (v) => setState(() => _simulatedWeight = v),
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

class _InsightMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final Color tint;
  const _InsightMetricTile({
    required this.label,
    required this.value,
    required this.sub,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: HomeUi.subtleCardDecoration(
          radius: 16,
          borderColor: tint.withOpacity(0.28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                    color: tint,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7)),
            const SizedBox(height: 5),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: HomeUi.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: HomeUi.mutedText, fontSize: 10.5)),
          ],
        ),
      );
}

class _PersonalDetailsCard extends StatelessWidget {
  final HealthProfile profile;
  final double bmi;
  const _PersonalDetailsCard({required this.profile, required this.bmi});

  @override
  Widget build(BuildContext context) {
    final healthy = ProfileHealthInsights.healthyWeightRange(profile.heightCm);
    final difference = profile.currentWeightKg - profile.targetWeightKg;
    final category = AdultBmiCategory.fromValue(bmi);
    return _Panel(
        title: 'Personal BMI details',
        child: Column(children: [
          _DetailRow(
              label: 'Current BMI',
              value: '${bmi.toStringAsFixed(1)} · ${category.label}'),
          _DetailRow(
              label: 'Height',
              value: profile.formattedHeight),
          _DetailRow(
              label: 'Current weight',
              value: '${profile.currentWeightKg.toStringAsFixed(1)} kg'),
          _DetailRow(
              label: 'Reference weight range',
              value:
                  '${healthy.min.toStringAsFixed(1)}–${healthy.max.toStringAsFixed(1)} kg'),
          _DetailRow(
              label: 'Current vs target',
              value:
                  '${difference.abs().toStringAsFixed(1)} kg ${difference == 0 ? 'at target' : difference > 0 ? 'above target' : 'below target'}',
              last: true),
          const SizedBox(height: 8),
          const Text(
              'BMI is a screening measure and does not distinguish muscle from fat or replace an individual health assessment.',
              style: TextStyle(color: HomeUi.mutedText, fontSize: 11, height: 1.4)),
        ]));
  }
}

class _FitnessPlanCard extends StatelessWidget {
  final HealthProfile profile;
  final int averageSteps;
  final List<WeightRecord> weights;
  const _FitnessPlanCard(
      {required this.profile,
      required this.averageSteps,
      required this.weights});

  String get timeline {
    if (weights.length < 2)
      return 'Add a few weight records over time to estimate a trend.';
    final first = weights.first;
    final last = weights.last;
    final elapsedWeeks =
        last.recordedAt.difference(first.recordedAt).inDays / 7;
    if (elapsedWeeks < 4)
      return 'Keep logging for at least 4 weeks to estimate a personal trend.';
    final direction = profile.targetWeightKg - profile.currentWeightKg;
    final weeklyRate = (last.weightKg - first.weightKg) / elapsedWeeks;
    if (direction == 0 ||
        direction * weeklyRate <= 0 ||
        weeklyRate.abs() < 0.05)
      return 'A reliable goal timeline is not available from the current trend.';
    final weeks = (direction / weeklyRate).abs();
    if (!weeks.isFinite || weeks > 520)
      return 'A reliable goal timeline is not available from the current trend.';
    return 'At your recent trend: about ${(weeks / 4.345).ceil()} months. This is an estimate, not a prediction.';
  }

  @override
  Widget build(BuildContext context) {
    final steps =
        ProfileHealthInsights.suggestedDailySteps(profile, averageSteps);
    final minutes = (steps / 100).round().clamp(20, 60);
    final distance = ProfileHealthInsights.estimatedDistanceKm(steps, profile);
    final bmi =
        ProfileHealthInsights.bmi(profile.currentWeightKg, profile.heightCm);
    final maintenance = profile.age != null && bmi >= 18.5 && bmi < 25;
    return _Panel(
      title: 'Your Personal Fitness Plan',
      subtitle:
          'A gradual activity target based on your recent movement and profile.',
      trailing:
          const Icon(Icons.auto_awesome_rounded, color: HomeUi.emeraldDark),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (maintenance)
          const _PlanCallout(
              message:
                  'Your BMI is within the adult reference range. This plan prioritizes maintaining your weight and building fitness.'),
        if (!maintenance)
          const _PlanCallout(
              message:
                  'Build from your current routine gradually. Walking can support health, but does not guarantee a specific weight change.'),
        const SizedBox(height: 10),
        _DetailRow(
            label: 'Daily steps',
            value: '${_formatSteps(steps)} steps',
            accent: true),
        _DetailRow(
            label: 'Estimated walking time', value: '$minutes min / day'),
        _DetailRow(
            label: 'Estimated distance',
            value: '${distance.toStringAsFixed(1)} km / day'),
        _DetailRow(
            label: 'Starting daily activity target',
            value: '$minutes min of walking'),
        _DetailRow(
            label: 'Weekly activity target',
            value: profile.age != null && profile.age! < 18
                ? 'Age-specific guidance'
                : 'Build gradually toward 150 min',
            last: true),
        if (averageSteps > 0) ...[
          const SizedBox(height: 6),
          Text('Based on a ${_formatSteps(averageSteps)}-step daily average.',
              style: const TextStyle(color: HomeUi.mutedText, fontSize: 11)),
        ],
        const SizedBox(height: 12),
        const Text('Weight progress',
            style: TextStyle(
                color: HomeUi.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 5),
        Text(
            '${(profile.currentWeightKg - profile.targetWeightKg).abs().toStringAsFixed(1)} kg ${profile.currentWeightKg == profile.targetWeightKg ? 'at target' : profile.currentWeightKg > profile.targetWeightKg ? 'to your selected target' : 'below your selected target'}',
            style: const TextStyle(color: HomeUi.textSecondary, fontSize: 12)),
        const SizedBox(height: 4),
        Text(timeline,
            style: const TextStyle(
                color: HomeUi.mutedText, fontSize: 11, height: 1.4)),
        const SizedBox(height: 12),
        const Text(
            'Start at a comfortable pace, increase in small steps, and pause if activity causes pain, dizziness, or unusual breathlessness. Ask a clinician for guidance if you have health concerns.',
            style:
                TextStyle(color: HomeUi.mutedText, fontSize: 11, height: 1.4)),
      ]),
    );
  }
}

class _PlanCallout extends StatelessWidget {
  final String message;
  const _PlanCallout({required this.message});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: HomeUi.mintBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: HomeUi.emeraldAccent.withOpacity(0.25))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.info_outline_rounded,
            color: HomeUi.emeraldDark, size: 17),
        const SizedBox(width: 8),
        Expanded(
            child: Text(message,
                style: const TextStyle(
                    color: HomeUi.textSecondary, fontSize: 11, height: 1.4)))
      ]));
}

class _ProgressChartCard extends StatelessWidget {
  final _ChartMetric metric;
  final _ChartRange range;
  final List<WeightRecord> weights;
  final List<ActivityDay> activity;
  final double heightCm;
  final bool loading;
  final ValueChanged<_ChartMetric> onMetricChanged;
  final ValueChanged<_ChartRange> onRangeChanged;
  const _ProgressChartCard(
      {required this.metric,
      required this.range,
      required this.weights,
      required this.activity,
      required this.heightCm,
      required this.loading,
      required this.onMetricChanged,
      required this.onRangeChanged});

  @override
  Widget build(BuildContext context) {
    final data = _series();
    return _Panel(
      title: 'Progress tracking',
      subtitle: 'Select a metric and time period.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 14),
        Wrap(
            spacing: 7,
            runSpacing: 7,
            children: _ChartMetric.values
                .map((item) => _choice(
                    item.label, metric == item, () => onMetricChanged(item)))
                .toList()),
        const SizedBox(height: 13),
        Row(
            children: _ChartRange.values
                .map((item) => Expanded(
                    child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: _choice(item.label, range == item,
                            () => onRangeChanged(item),
                            expanded: true))))
                .toList()),
        const SizedBox(height: 15),
        if (loading)
          const SizedBox(
              height: 190,
              child: Center(
                  child: CircularProgressIndicator(color: HomeUi.emeraldDark)))
        else if (data.length < 2 || data.every((point) => point.y == 0))
          const SizedBox(height: 190, child: _NoChartData())
        else
          SizedBox(height: 190, child: LineChart(_chartData(data))),
        const SizedBox(height: 10),
        const Text(
            'Weight and BMI are derived from your saved measurements. Daily activity history depends on recorded or synced data.',
            style:
                TextStyle(color: HomeUi.mutedText, fontSize: 10.5, height: 1.4)),
      ]),
    );
  }

  String get metricLabel => switch (metric) {
        _ChartMetric.weight => 'Weight (kg)',
        _ChartMetric.bmi => 'BMI',
        _ChartMetric.steps => 'Steps',
        _ChartMetric.calories => 'Calories (kcal)',
        _ChartMetric.distance => 'Distance (km)'
      };
  Color get metricColor => switch (metric) {
        _ChartMetric.weight => HomeUi.skyAccent,
        _ChartMetric.bmi => HomeUi.emeraldDark,
        _ChartMetric.steps => HomeUi.emeraldAccent,
        _ChartMetric.calories => HomeUi.amberAccent,
        _ChartMetric.distance => HomeUi.tealAccent
      };

  List<FlSpot> _series() {
    if (metric == _ChartMetric.weight || metric == _ChartMetric.bmi) {
      final filtered = weights
          .where((entry) => entry.recordedAt
              .isAfter(DateTime.now().subtract(range.duration)))
          .toList();
      return [
        for (var i = 0; i < filtered.length; i++)
          FlSpot(
              i.toDouble(),
              metric == _ChartMetric.weight
                  ? filtered[i].weightKg
                  : ProfileHealthInsights.bmi(filtered[i].weightKg, heightCm))
      ];
    }
    final filtered = activity
        .where(
            (day) => day.date.isAfter(DateTime.now().subtract(range.duration)))
        .toList();
    return [
      for (var i = 0; i < filtered.length; i++)
        FlSpot(
            i.toDouble(),
            switch (metric) {
              _ChartMetric.steps => filtered[i].steps.toDouble(),
              _ChartMetric.calories => filtered[i].calories,
              _ChartMetric.distance => filtered[i].distanceMeters / 1000,
              _ => 0,
            }),
    ];
  }

  Widget _choice(String label, bool selected, VoidCallback onTap,
          {bool expanded = false}) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
            width: expanded ? double.infinity : null,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
                color: selected ? HomeUi.mintBg : HomeUi.cardElevated,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                    color: selected
                        ? HomeUi.emeraldDark.withOpacity(0.45)
                        : HomeUi.cardBorder)),
            child: Text(label,
                style: TextStyle(
                    color:
                        selected ? HomeUi.emeraldDark : HomeUi.textSecondary,
                    fontSize: 10.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500))),
      );

  LineChartData _chartData(List<FlSpot> data) {
    final ys = data.map((point) => point.y);
    final minY = ys.reduce(math.min);
    final maxY = ys.reduce(math.max);
    final padding =
        maxY == minY ? math.max(maxY * 0.08, 1) : (maxY - minY) * 0.22;
    return LineChartData(
      minX: 0,
      maxX: math.max(1, data.length - 1).toDouble(),
      minY: math.max(0, minY - padding),
      maxY: maxY + padding,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: math.max((maxY - minY) / 4, 1),
        getDrawingHorizontalLine: _gridHorizontalLine,
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 25,
            interval: data.length > 7 ? (data.length / 4).ceilToDouble() : 1,
            getTitlesWidget: (value, meta) => Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(_xLabel(data, value),
                  style: const TextStyle(color: HomeUi.mutedText, fontSize: 9)),
            ),
          ),
        ),
      ),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          tooltipBgColor: HomeUi.textPrimary,
          getTooltipItems: (spots) => spots
              .map(
                (spot) => LineTooltipItem(
                  '${spot.y.toStringAsFixed(metric == _ChartMetric.steps ? 0 : 1)} ${metricLabel.split(' ').first}',
                  const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600),
                ),
              )
              .toList(),
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: data,
          isCurved: true,
          curveSmoothness: 0.2,
          color: metricColor,
          barWidth: 3,
          dotData: FlDotData(
            show: data.length <= 12,
            getDotPainter: (spot, percent, barData, index) =>
                FlDotCirclePainter(
              radius: 3,
              color: metricColor,
              strokeWidth: 1.5,
              strokeColor: HomeUi.cardSurface,
            ),
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              colors: [
                metricColor.withOpacity(0.22),
                metricColor.withOpacity(0.01)
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ],
    );
  }

  String _xLabel(List<FlSpot> data, double value) {
    final index = value.round().clamp(0, data.length - 1);
    if (metric == _ChartMetric.weight || metric == _ChartMetric.bmi) {
      final filtered = weights
          .where((entry) => entry.recordedAt
              .isAfter(DateTime.now().subtract(range.duration)))
          .toList();
      if (filtered.isNotEmpty)
        return '${filtered[index].recordedAt.day}/${filtered[index].recordedAt.month}';
    } else {
      final filtered = activity
          .where((day) =>
              day.date.isAfter(DateTime.now().subtract(range.duration)))
          .toList();
      if (filtered.isNotEmpty)
        return '${filtered[index].date.day}/${filtered[index].date.month}';
    }
    return '';
  }
}

extension on _ChartRange {
  Duration get duration => switch (this) {
        _ChartRange.week => const Duration(days: 7),
        _ChartRange.month => const Duration(days: 30),
        _ChartRange.year => const Duration(days: 365)
      };
  String get label => switch (this) {
        _ChartRange.week => 'Week',
        _ChartRange.month => 'Month',
        _ChartRange.year => 'Year'
      };
}

extension on _ChartMetric {
  String get label => switch (this) {
        _ChartMetric.weight => 'Weight',
        _ChartMetric.bmi => 'BMI',
        _ChartMetric.steps => 'Steps',
        _ChartMetric.calories => 'Calories',
        _ChartMetric.distance => 'Distance'
      };
}

const FlLine _gridLine =
    FlLine(color: HomeUi.cardBorder, strokeWidth: 1, dashArray: [4, 4]);
FlLine _gridHorizontalLine(double value) => _gridLine;

class _NoChartData extends StatelessWidget {
  const _NoChartData();
  @override
  Widget build(BuildContext context) =>
      const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.show_chart_rounded, color: HomeUi.mutedText, size: 26),
        SizedBox(height: 9),
        Text('Not enough history yet',
            style: TextStyle(
                color: HomeUi.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600)),
        SizedBox(height: 4),
        Text('Keep logging measurements and activity to build your chart.',
            textAlign: TextAlign.center,
            style: TextStyle(color: HomeUi.mutedText, fontSize: 11))
      ]);
}

class _Panel extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;
  const _Panel(
      {required this.title, required this.child, this.subtitle, this.trailing});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: HomeUi.cardDecoration(radius: 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(title,
                    style: const TextStyle(
                        color: HomeUi.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700))),
            if (trailing != null) trailing!
          ]),
          if (subtitle != null) ...[
            const SizedBox(height: 5),
            Text(subtitle!,
                style: const TextStyle(
                    color: HomeUi.mutedText, fontSize: 11, height: 1.35))
          ],
          child,
        ]),
      );
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool last;
  final bool accent;
  const _DetailRow(
      {required this.label,
      required this.value,
      this.last = false,
      this.accent = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
            border: last
                ? null
                : const Border(bottom: BorderSide(color: HomeUi.cardBorder))),
        child: Row(children: [
          Expanded(
              child: Text(label,
                  style:
                      const TextStyle(color: HomeUi.mutedText, fontSize: 12))),
          const SizedBox(width: 10),
          Flexible(
              child: Text(value,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      color: accent ? HomeUi.emeraldDark : HomeUi.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)))
        ]),
      );
}

class _HealthDisclaimer extends StatelessWidget {
  const _HealthDisclaimer();
  @override
  Widget build(BuildContext context) => const Text(
      'BMI and activity estimates are for general information only. They do not diagnose health conditions or guarantee weight change. Seek personalized medical advice when needed.',
      style: TextStyle(color: HomeUi.mutedText, fontSize: 10.5, height: 1.45));
}
