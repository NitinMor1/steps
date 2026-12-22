import '../models/health_profile.dart';

enum UserGender { male, female, other }

class BiometricProfile {
  final double heightCm;
  final double weightKg;
  final int age;
  final UserGender gender;

  const BiometricProfile({
    this.heightCm = 170.0,
    this.weightKg = 70.0,
    this.age = 28,
    this.gender = UserGender.male,
  });

  /// Factory from user preference or profile json
  factory BiometricProfile.fromMap(Map<String, dynamic>? data) {
    if (data == null) return const BiometricProfile();

    final genderStr = data['gender']?.toString().toUpperCase() ?? 'MALE';
    final gender = genderStr == 'FEMALE'
        ? UserGender.female
        : (genderStr == 'MALE' ? UserGender.male : UserGender.other);

    return BiometricProfile(
      heightCm: (data['heightCm'] as num?)?.toDouble() ?? 170.0,
      weightKg: (data['weightKg'] as num?)?.toDouble() ?? 70.0,
      age: (data['age'] as num?)?.toInt() ?? 28,
      gender: gender,
    );
  }

  Map<String, dynamic> toMap() => {
        'heightCm': heightCm,
        'weightKg': weightKg,
        'age': age,
        'gender': gender.name,
      };
}

/// Science-backed multi-factor health calculations (ACSM & Mifflin-St Jeor)
class HealthCalculator {
  /// 1. Calculate personalized stride length based on height & gender
  /// Average adult stride:
  /// - Men: ~41.5% of height
  /// - Women: ~41.3% of height
  static double calculateStrideLengthMeters(BiometricProfile profile) {
    final factor = profile.gender == UserGender.female ? 0.413 : 0.415;
    return (profile.heightCm * factor) / 100.0;
  }

  /// 2. Calculate Distance (in meters & kilometers) from steps
  static double calculateDistanceMeters(int steps, BiometricProfile profile) {
    if (steps <= 0) return 0.0;
    final strideMeters = calculateStrideLengthMeters(profile);
    return steps * strideMeters;
  }

  static double calculateDistanceKm(int steps, BiometricProfile profile) {
    return calculateDistanceMeters(steps, profile) / 1000.0;
  }

  /// 3. Calculate Active Calories burned from steps
  /// Uses body mass (kg), personalized stride distance, and metabolic equivalent.
  /// ACSM formula: Walking 1 km burns ~0.75 kcal per kg of body mass.
  static double calculateActiveCalories(
    int steps,
    BiometricProfile profile, {
    double speedKmH = 4.5, // average walking speed 4.5 km/h
  }) {
    if (steps <= 0) return 0.0;

    final distanceKm = calculateDistanceKm(steps, profile);

    // Speed multiplier (brisk walk vs casual stroll vs running)
    double speedFactor = 0.75;
    if (speedKmH > 7.0) {
      speedFactor = 1.05; // Running
    } else if (speedKmH >= 5.0) {
      speedFactor = 0.85; // Brisk walk
    } else {
      speedFactor = 0.73; // Moderate / Casual walk
    }

    final calories = distanceKm * profile.weightKg * speedFactor;
    return double.parse(calories.toStringAsFixed(1));
  }

  /// 4. Calculate Basal Metabolic Rate (BMR) - Resting Calories
  /// Mifflin-St Jeor Equation
  static double calculateDailyBmr(BiometricProfile profile) {
    if (profile.gender == UserGender.female) {
      return (10 * profile.weightKg) + (6.25 * profile.heightCm) - (5 * profile.age) - 161;
    } else {
      return (10 * profile.weightKg) + (6.25 * profile.heightCm) - (5 * profile.age) + 5;
    }
  }

  /// Get resting calories burned up to the current hour of the day
  static double calculateRestingCaloriesToday(BiometricProfile profile) {
    final dailyBmr = calculateDailyBmr(profile);
    final now = DateTime.now();
    final fractionOfDay = (now.hour * 60 + now.minute) / 1440.0;
    return double.parse((dailyBmr * fractionOfDay).toStringAsFixed(1));
  }

  /// 5. Estimated active minutes (assuming ~100 steps per minute during movement)
  static int calculateActiveMinutes(int steps) {
    if (steps <= 0) return 0;
    return (steps / 100).round();
  }

  /// 6. Baseline non-exercise activity (NEAT) multiplier above BMR
  /// (excludes dedicated walking steps so steps are not double-counted).
  static double calculateNeatMultiplier(ActivityLevel level) {
    return switch (level) {
      ActivityLevel.sedentary => 1.12,
      ActivityLevel.lightlyActive => 1.18,
      ActivityLevel.moderatelyActive => 1.25,
      ActivityLevel.veryActive => 1.32,
    };
  }

  /// 7. Full-day energy expenditure (BMR + baseline NEAT + step burn)
  static ({double bmr, double neat, double activeSteps, double total})
      calculateFullDayBurn({
    required BiometricProfile profile,
    required ActivityLevel activityLevel,
    required double activeStepCalories,
  }) {
    final bmr = calculateDailyBmr(profile);
    final neat = bmr * (calculateNeatMultiplier(activityLevel) - 1.0);
    final total = bmr + neat + activeStepCalories;
    return (bmr: bmr, neat: neat, activeSteps: activeStepCalories, total: total);
  }

  /// 8. Goal-adjusted daily calorie budget
  static int calculateDailyCalorieBudget({
    required double fullDayBurn,
    required double currentWeightKg,
    required double targetWeightKg,
  }) {
    if (targetWeightKg > 0 && targetWeightKg < currentWeightKg - 0.4) {
      // Safe ~0.4 kg/week fat-loss target
      return (fullDayBurn - 400).round().clamp(1200, 4500);
    }
    if (targetWeightKg > 0 && targetWeightKg > currentWeightKg + 0.4) {
      // Healthy lean-gain surplus
      return (fullDayBurn + 350).round().clamp(1400, 5000);
    }
    return fullDayBurn.round().clamp(1200, 5000);
  }
}
