import '../services/health_calculator.dart';

enum ActivityLevel { sedentary, lightlyActive, moderatelyActive, veryActive }

extension ActivityLevelLabel on ActivityLevel {
  String get label => switch (this) {
        ActivityLevel.sedentary => 'Sedentary',
        ActivityLevel.lightlyActive => 'Lightly Active',
        ActivityLevel.moderatelyActive => 'Moderately Active',
        ActivityLevel.veryActive => 'Very Active',
      };

  String get apiValue => switch (this) {
        ActivityLevel.sedentary => 'SEDENTARY',
        ActivityLevel.lightlyActive => 'LIGHTLY_ACTIVE',
        ActivityLevel.moderatelyActive => 'MODERATELY_ACTIVE',
        ActivityLevel.veryActive => 'VERY_ACTIVE',
      };

  static ActivityLevel fromValue(Object? value) {
    final normalized = value?.toString().toUpperCase().replaceAll(' ', '_');
    return ActivityLevel.values.firstWhere(
      (level) =>
          level.apiValue == normalized ||
          level.name.toUpperCase() == normalized,
      orElse: () => ActivityLevel.sedentary,
    );
  }
}

class HealthProfile {
  final String name;
  final DateTime? dateOfBirth;
  final double heightCm;
  final String heightUnit;
  final double currentWeightKg;
  final double targetWeightKg;
  final UserGender gender;
  final ActivityLevel activityLevel;
  final double? waistCm;
  final double? bodyFatPercent;
  final String? avatarUrl;

  const HealthProfile({
    required this.name,
    required this.dateOfBirth,
    required this.heightCm,
    this.heightUnit = 'cm',
    required this.currentWeightKg,
    required this.targetWeightKg,
    required this.gender,
    required this.activityLevel,
    this.waistCm,
    this.bodyFatPercent,
    this.avatarUrl,
  });

  int? get age {
    final dob = dateOfBirth;
    if (dob == null) return null;
    final now = DateTime.now();
    var years = now.year - dob.year;
    if (now.month < dob.month || (now.month == dob.month && now.day < dob.day))
      years--;
    return years;
  }

  String get formattedHeight {
    if (heightUnit == 'ft') {
      final totalInches = (heightCm / 2.54).round();
      final feet = totalInches ~/ 12;
      final inches = totalInches % 12;
      return "$feet'$inches\" (${(heightCm / 30.48).toStringAsFixed(1)} ft)";
    }
    return '${heightCm.toStringAsFixed(0)} cm';
  }

  String get shortFormattedHeight {
    if (heightUnit == 'ft') {
      return '${(heightCm / 30.48).toStringAsFixed(1)} ft';
    }
    return '${heightCm.toStringAsFixed(0)} cm';
  }

  BiometricProfile get biometric => BiometricProfile(
        heightCm: heightCm,
        weightKg: currentWeightKg,
        age: age ?? 28,
        gender: gender,
      );

  HealthProfile copyWith({
    String? name,
    DateTime? dateOfBirth,
    double? heightCm,
    String? heightUnit,
    double? currentWeightKg,
    double? targetWeightKg,
    UserGender? gender,
    ActivityLevel? activityLevel,
    double? waistCm,
    double? bodyFatPercent,
    String? avatarUrl,
    bool clearWaist = false,
    bool clearBodyFat = false,
  }) =>
      HealthProfile(
        name: name ?? this.name,
        dateOfBirth: dateOfBirth ?? this.dateOfBirth,
        heightCm: heightCm ?? this.heightCm,
        heightUnit: heightUnit ?? this.heightUnit,
        currentWeightKg: currentWeightKg ?? this.currentWeightKg,
        targetWeightKg: targetWeightKg ?? this.targetWeightKg,
        gender: gender ?? this.gender,
        activityLevel: activityLevel ?? this.activityLevel,
        waistCm: clearWaist ? null : waistCm ?? this.waistCm,
        bodyFatPercent:
            clearBodyFat ? null : bodyFatPercent ?? this.bodyFatPercent,
        avatarUrl: avatarUrl ?? this.avatarUrl,
      );

  Map<String, dynamic> toApiJson() => {
        'name': name.trim(),
        'dob': dateOfBirth?.toIso8601String(),
        'gender': gender.name.toUpperCase(),
        'heightCm': heightCm,
        'currentWeightKg': currentWeightKg,
        'targetWeightKg': targetWeightKg,
        'activityLevel': activityLevel.apiValue,
        'waistCm': waistCm,
        'bodyFatPercent': bodyFatPercent,
      };

  factory HealthProfile.fromMap(
    Map<String, dynamic>? map, {
    required String fallbackName,
    required HealthProfile fallback,
  }) {
    if (map == null) return fallback.copyWith(name: fallbackName);
    final dobValue = map['dob'];
    final dob = dobValue == null
        ? fallback.dateOfBirth
        : DateTime.tryParse(dobValue.toString());
    final genderValue = map['gender']?.toString().toLowerCase();
    final gender = UserGender.values.firstWhere(
      (item) => item.name == genderValue,
      orElse: () => fallback.gender,
    );
    double number(String key, double previous) =>
        (map[key] as num?)?.toDouble() ?? previous;
    return HealthProfile(
      name: map['name']?.toString().trim().isNotEmpty == true
          ? map['name'].toString().trim()
          : fallbackName,
      dateOfBirth: dob,
      heightCm: number('heightCm', fallback.heightCm),
      heightUnit: map['heightUnit']?.toString() ?? fallback.heightUnit,
      currentWeightKg: number('currentWeightKg', fallback.currentWeightKg),
      targetWeightKg: number('targetWeightKg', fallback.targetWeightKg),
      gender: gender,
      activityLevel: ActivityLevelLabel.fromValue(
          map['activityLevel'] ?? fallback.activityLevel.apiValue),
      waistCm: (map['waistCm'] as num?)?.toDouble() ?? fallback.waistCm,
      bodyFatPercent: (map['bodyFatPercent'] as num?)?.toDouble() ??
          fallback.bodyFatPercent,
      avatarUrl: map['avatarUrl']?.toString() ?? fallback.avatarUrl,
    );
  }
}

class WeightRecord {
  final String id;
  final double weightKg;
  final double? bodyFatPercent;
  final DateTime recordedAt;

  const WeightRecord(
      {required this.id,
      required this.weightKg,
      required this.recordedAt,
      this.bodyFatPercent});

  factory WeightRecord.fromMap(Map<String, dynamic> map) => WeightRecord(
        id: (map['id'] ?? map['_id'] ?? '').toString(),
        weightKg: (map['weightKg'] as num?)?.toDouble() ?? 0,
        bodyFatPercent: (map['bodyFatPercent'] as num?)?.toDouble() ??
            (map['bodyFat'] as num?)?.toDouble(),
        recordedAt: DateTime.tryParse(
                (map['recordedAt'] ?? map['loggedAt'])?.toString() ?? '') ??
            DateTime.now(),
      );
}

class ActivityDay {
  final DateTime date;
  final int steps;
  final double distanceMeters;
  final double calories;
  final int activeMinutes;

  const ActivityDay(
      {required this.date,
      required this.steps,
      required this.distanceMeters,
      required this.calories,
      required this.activeMinutes});

  factory ActivityDay.fromMap(Map<String, dynamic> map) => ActivityDay(
        date:
            DateTime.tryParse(map['date']?.toString() ?? '') ?? DateTime.now(),
        steps: (map['steps'] as num?)?.toInt() ?? 0,
        distanceMeters: (map['distanceMeters'] as num?)?.toDouble() ?? 0,
        calories: (map['activeCalories'] as num?)?.toDouble() ??
            (map['calories'] as num?)?.toDouble() ??
            0,
        activeMinutes: (map['activeMinutes'] as num?)?.toInt() ?? 0,
      );
}
