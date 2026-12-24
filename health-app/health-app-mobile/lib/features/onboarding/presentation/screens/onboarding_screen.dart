import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../app/home_ui.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/services/health_calculator.dart';
import '../../../../core/services/step_tracker_service.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  final int _totalSteps = 5;

  // ── Selected values ──────────────────────────────────────────────────────
  String _selectedGender = 'male'; // 'male' or 'female'
  int _selectedAge = 28;

  // Height — stored as ft (double) and cm (int) separately
  String _heightUnit = 'ft'; // default ft
  double _selectedHeightFt = 5.0;
  int _selectedHeightCm = 152; // ≈ 5.0 ft

  // Weight — stored as kg (int) and lbs (int) separately
  String _weightUnit = 'kg'; // default kg
  int _selectedWeightKg = 76;
  int _selectedWeightLbs = 168; // ≈ 76 kg

  // Step goal
  int _selectedStepGoal = 6000;

  bool _isSaving = false;
  bool _showAllSetDialog = false;

  // ScrollControllers — recreated when unit changes so the wheel snaps correctly
  late FixedExtentScrollController _heightController;
  late FixedExtentScrollController _weightController;

  // ── ft values: 4.0 to 7.0 step 0.1 (31 items) ──────────────────────────
  static final List<double> _ftValues =
      List.generate(31, (i) => double.parse((4.0 + i * 0.1).toStringAsFixed(1)));

  // ── cm values: 130 to 230 (101 items) ───────────────────────────────────
  static final List<int> _cmValues = List.generate(101, (i) => 130 + i);

  // ── kg values: 30 to 200 (171 items) ────────────────────────────────────
  static final List<int> _kgValues = List.generate(171, (i) => 30 + i);

  // ── lbs values: 66 to 440 step 1 (375 items) ────────────────────────────
  static final List<int> _lbsValues = List.generate(375, (i) => 66 + i);

  // ── step-goal values: 1000 to 20000 step 500 (39 items) ─────────────────
  static final List<int> _stepGoals =
      List.generate(39, (i) => 1000 + i * 500);

  @override
  void initState() {
    super.initState();
    _heightController = FixedExtentScrollController(
      initialItem: _ftValues.indexWhere((v) => v == _selectedHeightFt).clamp(0, _ftValues.length - 1),
    );
    _weightController = FixedExtentScrollController(
      initialItem: _kgValues.indexWhere((v) => v == _selectedWeightKg).clamp(0, _kgValues.length - 1),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  // ── Unit toggle helpers ──────────────────────────────────────────────────
  void _switchHeightUnit(String unit) {
    if (unit == _heightUnit) return;
    setState(() {
      _heightUnit = unit;
      _heightController.dispose();
      if (unit == 'cm') {
        // Convert ft → cm
        _selectedHeightCm = (_selectedHeightFt * 30.48).round().clamp(130, 230);
        final idx = _cmValues.indexWhere((v) => v == _selectedHeightCm).clamp(0, _cmValues.length - 1);
        _heightController = FixedExtentScrollController(initialItem: idx);
      } else {
        // Convert cm → ft
        _selectedHeightFt =
            double.parse((_selectedHeightCm / 30.48).toStringAsFixed(1)).clamp(4.0, 7.0);
        final idx = _ftValues.indexWhere((v) => v == _selectedHeightFt).clamp(0, _ftValues.length - 1);
        _heightController = FixedExtentScrollController(initialItem: idx);
      }
    });
  }

  void _switchWeightUnit(String unit) {
    if (unit == _weightUnit) return;
    setState(() {
      _weightUnit = unit;
      _weightController.dispose();
      if (unit == 'lbs') {
        _selectedWeightLbs = (_selectedWeightKg * 2.20462).round().clamp(66, 440);
        final idx = _lbsValues.indexWhere((v) => v == _selectedWeightLbs).clamp(0, _lbsValues.length - 1);
        _weightController = FixedExtentScrollController(initialItem: idx);
      } else {
        _selectedWeightKg = (_selectedWeightLbs / 2.20462).round().clamp(30, 200);
        final idx = _kgValues.indexWhere((v) => v == _selectedWeightKg).clamp(0, _kgValues.length - 1);
        _weightController = FixedExtentScrollController(initialItem: idx);
      }
    });
  }

  // ── Navigation ───────────────────────────────────────────────────────────
  void _nextPage() {
    if (_currentStep < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _previousPage() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeInOutCubic,
      );
    } else {
      context.go('/auth/login');
    }
  }

  Future<void> _completeOnboarding() async {
    setState(() => _showAllSetDialog = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted && !_isSaving) {
      await _saveAndGoHome();
    }
  }

  Future<void> _saveAndGoHome() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final user = ref.read(authProvider).valueOrNull;
      if (user != null) {
        await prefs.setBool('has_completed_onboarding_${user.id}', true);
      }
      await prefs.setBool('has_completed_onboarding', true);
      await prefs.setString('user_height_unit', _heightUnit);

      // Compute canonical values
      final double heightInCm = _heightUnit == 'ft'
          ? _selectedHeightFt * 30.48
          : _selectedHeightCm.toDouble();

      final double weightInKg = _weightUnit == 'lbs'
          ? _selectedWeightLbs / 2.20462
          : _selectedWeightKg.toDouble();

      final genderEnum =
          _selectedGender == 'female' ? UserGender.female : UserGender.male;

      // Update local biometric profile
      await ref
          .read(stepTrackerProvider.notifier)
          .setStepGoal(_selectedStepGoal);
      await ref.read(stepTrackerProvider.notifier).updateBiometrics(
            heightCm: heightInCm,
            weightKg: weightInKg,
            age: _selectedAge,
            gender: genderEnum,
          );

      // Sync to backend if authenticated
      if (user != null && !user.isGuest) {
        try {
          final dio = ref.read(dioProvider);
          final birthYear = DateTime.now().year - _selectedAge;
          final dob = DateTime.utc(birthYear, 1, 1).toIso8601String();

          await dio.patch('/users/me/profile', data: {
            'gender': _selectedGender.toUpperCase(),
            'heightCm': heightInCm,
            'currentWeightKg': weightInKg,
            'dob': dob,
          });

          try {
            await dio.patch('/goals/steps', data: {'target': _selectedStepGoal});
          } catch (_) {}
        } catch (e) {
          debugPrint('Backend profile sync skipped: $e');
        }
      }

      if (mounted) context.go('/dashboard');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeUi.bgCanvas,
      body: HomeBackdrop(
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  const SizedBox(height: 12),
                  _buildTopBar(),
                  const SizedBox(height: 12),
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      physics: const NeverScrollableScrollPhysics(),
                      onPageChanged: (page) =>
                          setState(() => _currentStep = page),
                      children: [
                        _buildGenderStep(),
                        _buildAgeStep(),
                        _buildHeightStep(),
                        _buildWeightStep(),
                        _buildStepGoalStep(),
                      ],
                    ),
                  ),
                  _buildBottomButtons(),
                  const SizedBox(height: 20),
                ],
              ),
              if (_showAllSetDialog) _buildAllSetOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  // ── Top Bar ──────────────────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: _previousPage,
            child: const SizedBox(
              width: 38,
              height: 38,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Icon(Icons.arrow_back_rounded,
                    color: HomeUi.textPrimary, size: 21),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 7,
                color: HomeUi.cardBorder,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: (_currentStep + 1) / _totalSteps,
                  child: Container(
                    decoration: BoxDecoration(
                      color: HomeUi.emeraldDark,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: HomeUi.emeraldAccent.withOpacity(0.35),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 24),
          Text(
            '${_currentStep + 1} / $_totalSteps',
            style: const TextStyle(
              color: HomeUi.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom Buttons ───────────────────────────────────────────────────────
  Widget _buildBottomButtons() {
    final isLastStep = _currentStep == _totalSteps - 1;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 4),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: HomeUi.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: _nextPage,
                style: ElevatedButton.styleFrom(
                  backgroundColor: HomeUi.cardSurface,
                  foregroundColor: HomeUi.textSecondary,
                  elevation: 0,
                  side: const BorderSide(color: HomeUi.cardBorder),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                ),
                child: const Text('Skip',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: _nextPage,
                style: ElevatedButton.styleFrom(
                  backgroundColor: HomeUi.emeraldDark,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                ),
                child: Text(
                  isLastStep ? 'Finish' : 'Continue',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Step 1 — Select Your Gender
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildGenderStep() {
    return Column(
      children: [
        const SizedBox(height: 8),
        const Text(
          'Select Your Gender',
          style: TextStyle(
            color: HomeUi.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          "Let's start by understanding you.",
          style: TextStyle(color: HomeUi.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildGenderPhoto(
                label: 'Man',
                asset: 'assets/images/gender_man.png',
                isSelected: _selectedGender == 'male',
                onTap: () => setState(() => _selectedGender = 'male'),
              ),
              _buildGenderPhoto(
                label: 'Woman',
                asset: 'assets/images/gender_woman.png',
                isSelected: _selectedGender == 'female',
                onTap: () => setState(() => _selectedGender = 'female'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _buildGenderPhoto({
    required String label,
    required String asset,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.fromLTRB(7, 8, 7, 12),
          decoration: HomeUi.cardDecoration(
            radius: 22,
            color: isSelected ? HomeUi.mintBg : HomeUi.cardSurface,
            borderColor: isSelected ? HomeUi.emeraldDark : HomeUi.cardBorder,
          ).copyWith(
            border: Border.all(
              color: isSelected ? HomeUi.emeraldDark : HomeUi.cardBorder,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 4, 12),
                child: Column(
                  children: [
                    Expanded(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (isSelected)
                            Container(
                              width: 130,
                              height: 130,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        HomeUi.emeraldAccent.withOpacity(0.18),
                                    blurRadius: 45,
                                    spreadRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                          AnimatedScale(
                            scale: isSelected ? 1.08 : 0.96,
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutBack,
                            child: Image.asset(
                              asset,
                              fit: BoxFit.contain,
                              alignment: Alignment.bottomCenter,
                              filterQuality: FilterQuality.high,
                            ),
                          ),
                          Positioned(
                            top: 5,
                            right: 5,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              transitionBuilder: (child, animation) =>
                                  ScaleTransition(
                                scale: animation,
                                child: child,
                              ),
                              child: isSelected
                                  ? const Icon(
                                      Icons.check_circle,
                                      key: ValueKey('selected'),
                                      color: HomeUi.emeraldDark,
                                      size: 22,
                                    )
                                  : const SizedBox(
                                      key: ValueKey('unselected'),
                                      width: 22,
                                      height: 22,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 180),
                      style: TextStyle(
                        color: isSelected
                            ? HomeUi.emeraldDark
                            : HomeUi.textSecondary,
                        fontSize: 14,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w600,
                      ),
                      child: Text(label),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
  Widget _buildAgeStep() {
    final ages = List.generate(85, (i) => 12 + i);
    final initialIndex = ages.indexOf(_selectedAge).clamp(0, ages.length - 1);

    return Column(
      children: [
        const SizedBox(height: 10),
        const Text(
          'How Old Are You?',
          style: TextStyle(
              color: HomeUi.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text('Share your age with us.',
            style: TextStyle(color: HomeUi.textSecondary, fontSize: 15)),
        const Spacer(),
        SizedBox(
          height: 300,
          child: _buildWheelPicker(
            itemCount: ages.length,
            initialIndex: initialIndex,
            onChanged: (i) => setState(() => _selectedAge = ages[i]),
            labelBuilder: (i) {
              final age = ages[i];
              final sel = age == _selectedAge;
              return _buildWheelItem('$age', sel, suffix: sel ? ' years' : '');
            },
          ),
        ),
        const Spacer(),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Step 3 — What's Your Height?
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildHeightStep() {
    final isFt = _heightUnit == 'ft';
    final itemCount = isFt ? _ftValues.length : _cmValues.length;

    return Column(
      children: [
        const SizedBox(height: 10),
        const Text(
          "What's Your Height?",
          style: TextStyle(
              color: HomeUi.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text('How tall are you?',
            style: TextStyle(color: HomeUi.textSecondary, fontSize: 15)),
        const SizedBox(height: 18),

        // Unit toggle
        _buildUnitToggle(
          options: ['cm', 'ft'],
          selected: _heightUnit,
          onSelect: _switchHeightUnit,
        ),
        const Spacer(),

        // Wheel
        SizedBox(
          height: 300,
          child: _buildWheelPickerWithController(
            controller: _heightController,
            itemCount: itemCount,
            onChanged: (i) {
              if (isFt) {
                setState(() => _selectedHeightFt = _ftValues[i]);
              } else {
                setState(() => _selectedHeightCm = _cmValues[i]);
              }
            },
            labelBuilder: (i) {
              if (isFt) {
                final val = _ftValues[i];
                final sel = val == _selectedHeightFt;
                return _buildWheelItem(val.toStringAsFixed(1), sel, suffix: sel ? ' ft' : '');
              } else {
                final val = _cmValues[i];
                final sel = val == _selectedHeightCm;
                return _buildWheelItem('$val', sel, suffix: sel ? ' cm' : '');
              }
            },
          ),
        ),
        const Spacer(),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Step 4 — What's Your Weight?
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildWeightStep() {
    final isKg = _weightUnit == 'kg';
    final itemCount = isKg ? _kgValues.length : _lbsValues.length;

    return Column(
      children: [
        const SizedBox(height: 10),
        const Text(
          "What's Your Weight?",
          style: TextStyle(
              color: HomeUi.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text('Share your weight with us.',
            style: TextStyle(color: HomeUi.textSecondary, fontSize: 15)),
        const SizedBox(height: 18),

        // Unit toggle
        _buildUnitToggle(
          options: ['kg', 'lbs'],
          selected: _weightUnit,
          onSelect: _switchWeightUnit,
        ),
        const Spacer(),

        // Wheel
        SizedBox(
          height: 300,
          child: _buildWheelPickerWithController(
            controller: _weightController,
            itemCount: itemCount,
            onChanged: (i) {
              if (isKg) {
                setState(() => _selectedWeightKg = _kgValues[i]);
              } else {
                setState(() => _selectedWeightLbs = _lbsValues[i]);
              }
            },
            labelBuilder: (i) {
              if (isKg) {
                final val = _kgValues[i];
                final sel = val == _selectedWeightKg;
                return _buildWheelItem('$val', sel, suffix: sel ? ' kg' : '');
              } else {
                final val = _lbsValues[i];
                final sel = val == _selectedWeightLbs;
                return _buildWheelItem('$val', sel, suffix: sel ? ' lbs' : '');
              }
            },
          ),
        ),
        const Spacer(),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Step 5 — Set Your Step Goal
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildStepGoalStep() {
    final initialIndex =
        _stepGoals.indexOf(_selectedStepGoal).clamp(0, _stepGoals.length - 1);

    return Column(
      children: [
        const SizedBox(height: 10),
        const Text(
          'Set Your Step Goal',
          style: TextStyle(
              color: HomeUi.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            'Choose your daily step goal to stay motivated!',
            textAlign: TextAlign.center,
            style: TextStyle(color: HomeUi.textSecondary, fontSize: 15),
          ),
        ),
        const Spacer(),
        SizedBox(
          height: 300,
          child: _buildWheelPicker(
            itemCount: _stepGoals.length,
            initialIndex: initialIndex,
            onChanged: (i) => setState(() => _selectedStepGoal = _stepGoals[i]),
            labelBuilder: (i) {
              final g = _stepGoals[i];
              final sel = g == _selectedStepGoal;
              return _buildWheelItem('$g', sel, suffix: sel ? ' steps' : '');
            },
          ),
        ),
        const Spacer(),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Shared Wheel helpers
  // ══════════════════════════════════════════════════════════════════════════

  /// A generic wheel picker that creates its own controller.
  Widget _buildWheelPicker({
    required int itemCount,
    required int initialIndex,
    required ValueChanged<int> onChanged,
    required Widget Function(int index) labelBuilder,
  }) {
    return _buildWheelPickerWithController(
      controller: FixedExtentScrollController(initialItem: initialIndex),
      itemCount: itemCount,
      onChanged: onChanged,
      labelBuilder: labelBuilder,
    );
  }

  /// A wheel picker that uses an externally managed controller.
  Widget _buildWheelPickerWithController({
    required FixedExtentScrollController controller,
    required int itemCount,
    required ValueChanged<int> onChanged,
    required Widget Function(int index) labelBuilder,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: HomeUi.cardDecoration(radius: 24),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Center selection highlight band
          Positioned(
            top: 120,
            bottom: 120,
            left: 20,
            right: 20,
            child: Container(
              decoration: BoxDecoration(
                color: HomeUi.mintBg.withOpacity(0.55),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: HomeUi.emeraldDark.withOpacity(0.35),
                ),
              ),
            ),
          ),
          // Top accent line
          Positioned(
            top: 120,
            left: 36,
            right: 36,
            child: _selectionLine(),
          ),
          // Bottom accent line
          Positioned(
            bottom: 120,
            left: 36,
            right: 36,
            child: _selectionLine(),
          ),
          ListWheelScrollView.useDelegate(
            controller: controller,
            itemExtent: 58,
            perspective: 0.003,
            diameterRatio: 1.8,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: onChanged,
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: itemCount,
              builder: (context, index) => labelBuilder(index),
            ),
          ),
        ],
      ),
    );
  }

  Widget _selectionLine() {
    return Container(
      height: 1.8,
      decoration: BoxDecoration(
        color: HomeUi.emeraldDark,
        boxShadow: [
          BoxShadow(
            color: HomeUi.emeraldAccent.withOpacity(0.3),
            blurRadius: 6,
          ),
        ],
      ),
    );
  }

  Widget _buildWheelItem(String value, bool isSelected,
      {String suffix = ''}) {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              color: isSelected
                  ? HomeUi.textPrimary
                  : HomeUi.mutedText.withOpacity(0.55),
              fontSize: isSelected ? 36 : 22,
              fontWeight:
                  isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
          if (isSelected && suffix.isNotEmpty)
            Text(
              suffix,
              style: const TextStyle(
                color: HomeUi.emeraldDark,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }

  // ── Unit toggle pill row ─────────────────────────────────────────────────
  Widget _buildUnitToggle({
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelect,
  }) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: HomeUi.subtleCardDecoration(
        radius: 24,
        color: HomeUi.cardSurface,
        borderColor: HomeUi.cardBorder,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options
            .map((opt) => _buildUnitPill(opt, opt == selected, () => onSelect(opt)))
            .toList(),
      ),
    );
  }

  Widget _buildUnitPill(String title, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? HomeUi.emeraldDark : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : HomeUi.textSecondary,
            fontSize: 15,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // "You're All Set!" overlay
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildAllSetOverlay() {
    // Build a human-readable height string for the summary
    final String heightDisplay = _heightUnit == 'ft'
        ? '${_selectedHeightFt.toStringAsFixed(1)} ft'
        : '$_selectedHeightCm cm';
    final String weightDisplay = _weightUnit == 'kg'
        ? '$_selectedWeightKg kg'
        : '$_selectedWeightLbs lbs';

    return Container(
      color: HomeUi.textPrimary.withOpacity(0.45),
      alignment: Alignment.center,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: HomeUi.cardDecoration(radius: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: HomeUi.mintBg,
                  border: Border.all(color: HomeUi.emeraldDark, width: 2),
                ),
                child: const Icon(Icons.check_circle_rounded,
                    size: 50, color: HomeUi.emeraldDark),
              ),
              const SizedBox(height: 20),
              const Text(
                "You're All Set! 🎉",
                style: TextStyle(
                    color: HomeUi.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              const Text(
                'Your personalized fitness plan is ready to start tracking your daily progress.',
                style: TextStyle(
                    color: HomeUi.textSecondary, fontSize: 14, height: 1.4),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // Summary box
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 14),
                decoration: HomeUi.subtleCardDecoration(
                  radius: 18,
                  color: HomeUi.cardElevated,
                  borderColor: HomeUi.cardBorder,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildSummaryStatItem(
                        'Gender',
                        _selectedGender == 'female' ? 'Female' : 'Male'),
                    Container(
                        width: 1, height: 30, color: HomeUi.cardBorder),
                    _buildSummaryStatItem('Age', '$_selectedAge yrs'),
                    Container(
                        width: 1, height: 30, color: HomeUi.cardBorder),
                    _buildSummaryStatItem('Height', heightDisplay),
                    Container(
                        width: 1, height: 30, color: HomeUi.cardBorder),
                    _buildSummaryStatItem('Weight', weightDisplay),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveAndGoHome,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: HomeUi.emeraldDark,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shadowColor: HomeUi.emeraldDark.withOpacity(0.35),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.2),
                        )
                      : const Text('Go to Homepage',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryStatItem(String label, String value) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(
                color: HomeUi.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label,
            style:
                const TextStyle(color: HomeUi.mutedText, fontSize: 11)),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// Custom Painters — Stylised Athlete Silhouettes
// ════════════════════════════════════════════════════════════════════════════
