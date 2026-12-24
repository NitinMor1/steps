import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import '../models/health_profile.dart';
import 'health_calculator.dart';

enum AdultBmiCategory {
  underweight(
      'Underweight',
      '< 18.5',
      0,
      18.5,
      'A BMI below the adult reference range. BMI alone cannot tell whether a person is healthy.',
      'Discuss a persistent low BMI, recent unplanned weight loss, or symptoms with a healthcare professional.'),
  normal(
      'Normal',
      '18.5 – 24.9',
      18.5,
      25,
      'This falls within the commonly used adult BMI reference range.',
      'Focus on sustainable activity, strength, sleep, and maintaining your current weight if that is your goal.'),
  overweight(
      'Overweight',
      '25 – 29.9',
      25,
      30,
      'This is above the adult reference range. BMI is a screening measure and does not diagnose health.',
      'Consider discussing your overall health and goals with a healthcare professional. Small, sustainable habits can help.'),
  obesityI(
      'Obesity · class I',
      '30 – 34.9',
      30,
      35,
      'This BMI range is classified as class I obesity for adults. BMI is one indicator and does not measure body composition.',
      'A clinician can help assess your overall health and choose a safe, supportive plan.'),
  obesityII(
      'Obesity · class II',
      '35 – 39.9',
      35,
      40,
      'This BMI range is classified as class II obesity for adults. It is not a diagnosis by itself.',
      'Consider a clinician-guided discussion about your health and activity options.'),
  obesityIII(
      'Obesity · class III',
      '40+',
      40,
      60,
      'This BMI range is classified as class III obesity for adults. BMI is a screening indicator, not a complete assessment.',
      'A healthcare professional can offer an individualized assessment and ongoing support.');

  final String label;
  final String rangeLabel;
  final double min;
  final double max;
  final String meaning;
  final String nextStep;

  const AdultBmiCategory(this.label, this.rangeLabel, this.min, this.max,
      this.meaning, this.nextStep);

  static AdultBmiCategory fromValue(double bmi) =>
      values.lastWhere((category) => bmi >= category.min);
}

class ProfileHealthInsights {
  static Future<PediatricBmiResult?> pediatricBmiForAge(
      double bmi, HealthProfile profile) async {
    final dob = profile.dateOfBirth;
    if (dob == null || profile.gender == UserGender.other || bmi <= 0)
      return null;
    final ageMonths = DateTime.now().difference(dob).inDays / 30.4375;
    if (ageMonths < 61 || ageMonths > 228) return null;

    final sex = profile.gender == UserGender.female ? 'girls' : 'boys';
    final raw = await rootBundle
        .loadString('assets/health_reference/who_bmi_${sex}_lms.json');
    final rows =
        (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
    var lower = rows.first;
    var upper = rows.last;
    for (var index = 1; index < rows.length; index++) {
      if ((rows[index]['month'] as num).toDouble() >= ageMonths) {
        lower = rows[index - 1];
        upper = rows[index];
        break;
      }
    }
    final lowerMonth = (lower['month'] as num).toDouble();
    final upperMonth = (upper['month'] as num).toDouble();
    final fraction = upperMonth == lowerMonth
        ? 0.0
        : ((ageMonths - lowerMonth) / (upperMonth - lowerMonth))
            .clamp(0.0, 1.0);
    double interpolate(String key) =>
        (lower[key] as num).toDouble() +
        (((upper[key] as num).toDouble() - (lower[key] as num).toDouble()) *
            fraction);
    final l = interpolate('l');
    final m = interpolate('m');
    final s = interpolate('s');
    final z =
        l == 0 ? math.log(bmi / m) / s : (math.pow(bmi / m, l) - 1) / (l * s);
    final percentile = (_normalCdf(z.toDouble()) * 100).clamp(0.1, 99.9);
    final category = z < -3
        ? PediatricBmiCategory.severeThinness
        : z < -2
            ? PediatricBmiCategory.thinness
            : z <= 1
                ? PediatricBmiCategory.healthyRange
                : z <= 2
                    ? PediatricBmiCategory.overweight
                    : PediatricBmiCategory.obesity;
    return PediatricBmiResult(
        percentile: percentile,
        zScore: z.toDouble(),
        category: category,
        ageMonths: ageMonths);
  }

  static double _normalCdf(double value) {
    final absolute = value.abs();
    final t = 1 / (1 + 0.2316419 * absolute);
    final density = 0.3989422804014327 * math.exp(-absolute * absolute / 2);
    final tail = density *
        t *
        (0.319381530 +
            t *
                (-0.356563782 +
                    t * (1.781477937 + t * (-1.821255978 + t * 1.330274429))));
    return value >= 0 ? 1 - tail : tail;
  }

  static double bmi(double weightKg, double heightCm) {
    if (heightCm <= 0 || weightKg <= 0) return 0;
    final meters = heightCm / 100;
    return weightKg / (meters * meters);
  }

  static ({double min, double max}) healthyWeightRange(double heightCm) {
    final heightM = heightCm / 100;
    return (min: 18.5 * heightM * heightM, max: 24.9 * heightM * heightM);
  }

  /// Default target weight based on current BMI and healthy weight range.
  static double recommendedTargetWeightKg(
      double currentWeightKg, double heightCm) {
    if (heightCm <= 0 || currentWeightKg <= 0) return currentWeightKg;
    final bmiValue = bmi(currentWeightKg, heightCm);
    final category = AdultBmiCategory.fromValue(bmiValue);
    final range = healthyWeightRange(heightCm);
    if (category == AdultBmiCategory.underweight) {
      return double.parse(range.min.toStringAsFixed(1));
    }
    if (category != AdultBmiCategory.normal) {
      return double.parse(range.max.toStringAsFixed(1));
    }
    return double.parse(currentWeightKg.toStringAsFixed(1));
  }

  static int suggestedDailySteps(HealthProfile profile, int averageSteps) {
    final floor = switch (profile.activityLevel) {
      ActivityLevel.sedentary => 3000,
      ActivityLevel.lightlyActive => 4500,
      ActivityLevel.moderatelyActive => 6000,
      ActivityLevel.veryActive => 7500,
    };
    if (averageSteps <= 0) return floor;
    return (averageSteps + 500).clamp(floor, 10000);
  }

  static double estimatedDistanceKm(int steps, HealthProfile profile) =>
      (steps *
          profile.heightCm *
          (profile.gender == UserGender.female ? 0.413 : 0.415) /
          100) /
      1000;
}

enum PediatricBmiCategory {
  severeThinness('Severe thinness', 'Below −3 SD'),
  thinness('Thinness', 'Below −2 SD'),
  healthyRange('Within reference range', '−2 SD to +1 SD'),
  overweight('Overweight', 'Above +1 SD'),
  obesity('Obesity', 'Above +2 SD');

  final String label;
  final String rangeLabel;
  const PediatricBmiCategory(this.label, this.rangeLabel);
}

class PediatricBmiResult {
  final double percentile;
  final double zScore;
  final PediatricBmiCategory category;
  final double ageMonths;
  const PediatricBmiResult(
      {required this.percentile,
      required this.zScore,
      required this.category,
      required this.ageMonths});
}
