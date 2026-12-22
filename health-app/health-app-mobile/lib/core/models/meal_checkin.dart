import 'package:flutter/material.dart';

enum MealSlot {
  breakfast,
  lunch,
  teaCoffee,
  dinner,
}

extension MealSlotInfo on MealSlot {
  String get key => switch (this) {
        MealSlot.breakfast => 'breakfast',
        MealSlot.lunch => 'lunch',
        MealSlot.teaCoffee => 'tea_coffee',
        MealSlot.dinner => 'dinner',
      };

  String get shortLabel => switch (this) {
        MealSlot.breakfast => 'Breakfast',
        MealSlot.lunch => 'Lunch',
        MealSlot.teaCoffee => 'Tea/Coffee',
        MealSlot.dinner => 'Dinner',
      };

  String get promptTitle => switch (this) {
        MealSlot.breakfast => 'Breakfast mein kya liya?',
        MealSlot.lunch => 'Lunch kaisa raha?',
        MealSlot.teaCoffee => 'Aaj kitni Chai / Coffee li?',
        MealSlot.dinner => 'Dinner mein kya khaya?',
      };

  String get notificationBody => switch (this) {
        MealSlot.breakfast =>
          'Poha/Idli (Light), Roti-Sabzi (Moderate), ya Paratha (Heavy) — bina app khole tap karo',
        MealSlot.lunch =>
          'Khichdi/Salad (Light), Ghar ka Thali, ya Heavy — notification se hi 1-tap log karo',
        MealSlot.teaCoffee =>
          'None, No Sugar, ya With Sugar? Notification par hi 1-tap mein update karo',
        MealSlot.dinner =>
          'Soup/Khichdi (Light), Ghar ka Thali, ya Heavy — aaj ka balance update karo',
      };

  List<String> get quickNotificationOptionIds => switch (this) {
        MealSlot.breakfast => const ['bf_light', 'bf_moderate', 'bf_heavy'],
        MealSlot.lunch => const ['ln_light', 'ln_thali', 'ln_heavy'],
        MealSlot.teaCoffee => const ['tc_none', 'tc_no_sugar', 'tc_sugar'],
        MealSlot.dinner => const ['dn_light', 'dn_thali', 'dn_heavy'],
      };

  int get notificationId => switch (this) {
        MealSlot.breakfast => 9101,
        MealSlot.lunch => 9102,
        MealSlot.teaCoffee => 9103,
        MealSlot.dinner => 9104,
      };

  int get defaultHour => switch (this) {
        MealSlot.breakfast => 9,
        MealSlot.lunch => 14,
        MealSlot.teaCoffee => 17,
        MealSlot.dinner => 21,
      };

  int get defaultMinute => switch (this) {
        MealSlot.breakfast => 30,
        MealSlot.lunch => 0,
        MealSlot.teaCoffee => 30,
        MealSlot.dinner => 30,
      };

  static MealSlot? fromKey(String? raw) {
    for (final slot in MealSlot.values) {
      if (slot.key == raw) return slot;
    }
    return null;
  }
}

class MealOption {
  final String id;
  final String title;
  final String subtitle;
  final int approxCalories;
  final bool isSkipped;
  final IconData icon;

  const MealOption({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.approxCalories,
    required this.icon,
    this.isSkipped = false,
  });
}

class MealCheckinCatalog {
  static List<MealOption> optionsFor(MealSlot slot) {
    return switch (slot) {
      MealSlot.breakfast => const [
          MealOption(
            id: 'bf_light',
            title: 'Light',
            subtitle: 'Poha / Upma / Idli',
            approxCalories: 280,
            icon: Icons.eco_rounded,
          ),
          MealOption(
            id: 'bf_moderate',
            title: 'Moderate',
            subtitle: '2 Roti-Sabzi / Dalia / Oats',
            approxCalories: 450,
            icon: Icons.lunch_dining_rounded,
          ),
          MealOption(
            id: 'bf_heavy',
            title: 'Heavy',
            subtitle: 'Paratha / Chole-Bhature / Puri',
            approxCalories: 750,
            icon: Icons.local_fire_department_rounded,
          ),
          MealOption(
            id: 'bf_protein',
            title: 'Protein / Fruit',
            subtitle: 'Eggs / Sprouts / Shake',
            approxCalories: 320,
            icon: Icons.fitness_center_rounded,
          ),
          MealOption(
            id: 'bf_skipped',
            title: 'Skipped',
            subtitle: 'Is baar kuch nahi khaya',
            approxCalories: 0,
            icon: Icons.block_rounded,
            isSkipped: true,
          ),
        ],
      MealSlot.lunch => const [
          MealOption(
            id: 'ln_light',
            title: 'Light',
            subtitle: 'Salad / Khichdi / 1-2 Roti',
            approxCalories: 320,
            icon: Icons.eco_rounded,
          ),
          MealOption(
            id: 'ln_thali',
            title: 'Ghar ka Thali',
            subtitle: '2-3 Roti + Dal + Sabzi',
            approxCalories: 550,
            icon: Icons.rice_bowl_rounded,
          ),
          MealOption(
            id: 'ln_rice',
            title: 'Rice Meal',
            subtitle: 'Dal-Chawal / Rajma-Chawal',
            approxCalories: 650,
            icon: Icons.soup_kitchen_rounded,
          ),
          MealOption(
            id: 'ln_heavy',
            title: 'Heavy / Outside',
            subtitle: 'Biryani / Fried / Fast Food',
            approxCalories: 850,
            icon: Icons.local_fire_department_rounded,
          ),
          MealOption(
            id: 'ln_skipped',
            title: 'Skipped',
            subtitle: 'Is baar kuch nahi khaya',
            approxCalories: 0,
            icon: Icons.block_rounded,
            isSkipped: true,
          ),
        ],
      MealSlot.teaCoffee => const [
          MealOption(
            id: 'tc_none',
            title: 'None (0 cups)',
            subtitle: 'Aaj chai ya coffee nahi li',
            approxCalories: 0,
            icon: Icons.block_rounded,
            isSkipped: true,
          ),
          MealOption(
            id: 'tc_no_sugar',
            title: '1-2 cups (No Sugar)',
            subtitle: 'Bina cheeni ki chai / black coffee',
            approxCalories: 40,
            icon: Icons.coffee_rounded,
          ),
          MealOption(
            id: 'tc_sugar',
            title: '1-2 cups (With Sugar)',
            subtitle: 'Cheeni aur doodh ke saath',
            approxCalories: 120,
            icon: Icons.local_cafe_rounded,
          ),
          MealOption(
            id: 'tc_heavy',
            title: '3+ cups / Snacks',
            subtitle: 'Chai + biscuits / namkeen / samosa',
            approxCalories: 280,
            icon: Icons.bakery_dining_rounded,
          ),
        ],
      MealSlot.dinner => const [
          MealOption(
            id: 'dn_light',
            title: 'Light',
            subtitle: 'Soup / Khichdi / 1-2 Roti',
            approxCalories: 300,
            icon: Icons.eco_rounded,
          ),
          MealOption(
            id: 'dn_thali',
            title: 'Ghar ka Thali',
            subtitle: '2-3 Roti + Dal + Sabzi',
            approxCalories: 520,
            icon: Icons.rice_bowl_rounded,
          ),
          MealOption(
            id: 'dn_rice',
            title: 'Rice / Comfort',
            subtitle: 'Dal-Chawal / Pulao / Curd Rice',
            approxCalories: 620,
            icon: Icons.soup_kitchen_rounded,
          ),
          MealOption(
            id: 'dn_heavy',
            title: 'Heavy / Outside',
            subtitle: 'Paneer / Biryani / Fast Food',
            approxCalories: 880,
            icon: Icons.local_fire_department_rounded,
          ),
          MealOption(
            id: 'dn_skipped',
            title: 'Skipped',
            subtitle: 'Raat ko kuch nahi khaya',
            approxCalories: 0,
            icon: Icons.block_rounded,
            isSkipped: true,
          ),
        ],
    };
  }

  static MealOption? findOption(MealSlot slot, String? optionId) {
    if (optionId == null) return null;
    for (final opt in optionsFor(slot)) {
      if (opt.id == optionId) return opt;
    }
    return null;
  }
}

enum WeightVerdictTier {
  loss,
  slightLoss,
  neutral,
  slightGain,
  gain,
}

extension WeightVerdictTierInfo on WeightVerdictTier {
  String get label => switch (this) {
        WeightVerdictTier.loss => 'Weight Loss',
        WeightVerdictTier.slightLoss => 'Slight Loss',
        WeightVerdictTier.neutral => 'Neutral',
        WeightVerdictTier.slightGain => 'Slight Gain',
        WeightVerdictTier.gain => 'Weight Gain',
      };

  int get segmentIndex => switch (this) {
        WeightVerdictTier.loss => 0,
        WeightVerdictTier.slightLoss => 1,
        WeightVerdictTier.neutral => 2,
        WeightVerdictTier.slightGain => 3,
        WeightVerdictTier.gain => 4,
      };
}

class DailyWeightBalance {
  final int eatenCalories;
  final int burnedSoFarCalories;
  final int fullDayBurnCalories;
  final int dailyBudgetCalories;
  final int remainingBudgetCalories;
  final int bmrCalories;
  final int neatCalories;
  final int activeStepCalories;
  final int extraSnackCalories;
  final int netCalories;
  final double estimatedWeightChangeGrams;
  final int extraStepsNeeded;
  final int loggedCount;
  final bool isPartialDay;
  final int? weeklyAvgNetCalories;
  final WeightVerdictTier tier;
  final String headline;

  const DailyWeightBalance({
    required this.eatenCalories,
    required this.burnedSoFarCalories,
    required this.fullDayBurnCalories,
    required this.dailyBudgetCalories,
    required this.remainingBudgetCalories,
    required this.bmrCalories,
    required this.neatCalories,
    required this.activeStepCalories,
    required this.extraSnackCalories,
    required this.netCalories,
    required this.estimatedWeightChangeGrams,
    required this.extraStepsNeeded,
    required this.loggedCount,
    required this.isPartialDay,
    this.weeklyAvgNetCalories,
    required this.tier,
    required this.headline,
  });
}
