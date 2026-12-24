import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/home_ui.dart';
import '../../../../core/models/health_profile.dart';
import '../../../../core/providers/health_profile_provider.dart';
import '../../../../core/services/health_calculator.dart';

class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(healthProfileProvider);
    return Scaffold(
      backgroundColor: HomeUi.bgCanvas,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: HomeUi.textPrimary,
        title: const Text(
          'Edit profile',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: HomeBackdrop(
        child: SafeArea(
          child: profile.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: HomeUi.emeraldDark),
            ),
            error: (error, _) => Center(
              child: Text(
                'Could not load profile: $error',
                style: const TextStyle(color: HomeUi.textSecondary),
              ),
            ),
            data: (value) => _EditProfileForm(profile: value),
          ),
        ),
      ),
    );
  }
}

class _EditProfileForm extends ConsumerStatefulWidget {
  final HealthProfile profile;
  const _EditProfileForm({required this.profile});

  @override
  ConsumerState<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends ConsumerState<_EditProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _height;
  late final TextEditingController _weight;
  late final TextEditingController _target;
  late final TextEditingController _waist;
  late final TextEditingController _bodyFat;
  late DateTime? _dob;
  late UserGender _gender;
  late ActivityLevel _activityLevel;
  late String _heightUnit;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _heightUnit = profile.heightUnit;
    _name = TextEditingController(text: profile.name);
    _height = TextEditingController(
      text: _heightUnit == 'ft'
          ? (profile.heightCm / 30.48).toStringAsFixed(1)
          : profile.heightCm.toStringAsFixed(0),
    );
    _weight =
        TextEditingController(text: profile.currentWeightKg.toStringAsFixed(1));
    _target =
        TextEditingController(text: profile.targetWeightKg.toStringAsFixed(1));
    _waist =
        TextEditingController(text: profile.waistCm?.toStringAsFixed(1) ?? '');
    _bodyFat = TextEditingController(
        text: profile.bodyFatPercent?.toStringAsFixed(1) ?? '');
    _dob = profile.dateOfBirth;
    _gender = profile.gender;
    _activityLevel = profile.activityLevel;
  }

  @override
  void dispose() {
    _name.dispose();
    _height.dispose();
    _weight.dispose();
    _target.dispose();
    _waist.dispose();
    _bodyFat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: HomeUi.cardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _section('Personal details',
                      'Used to personalize your health profile.'),
                  const SizedBox(height: 16),
                  _textField(_name, 'Full name',
                      icon: Icons.person_outline_rounded,
                      requiredField: true,
                      maxLength: 70),
                  const SizedBox(height: 12),
                  _datePicker(),
                  const SizedBox(height: 12),
                  _dropdown<UserGender>(
                    label: 'Gender',
                    value: _gender,
                    items: UserGender.values,
                    labelOf: (value) =>
                        value.name[0].toUpperCase() + value.name.substring(1),
                    onChanged: (value) => setState(() => _gender = value!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: HomeUi.cardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _section('Body measurements',
                      'Update these whenever your measurements change.'),
                  const SizedBox(height: 16),
                  _heightFieldWithUnit(),
                  const SizedBox(height: 12),
                  _numericField(_weight, 'Current weight', 'kg',
                      min: 20, max: 500),
                  const SizedBox(height: 12),
                  _numericField(_target, 'Target weight', 'kg',
                      min: 20, max: 500),
                  const SizedBox(height: 12),
                  _dropdown<ActivityLevel>(
                    label: 'Activity level',
                    value: _activityLevel,
                    items: ActivityLevel.values,
                    labelOf: (value) => value.label,
                    onChanged: (value) =>
                        setState(() => _activityLevel = value!),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                        child: _numericField(_waist, 'Waist (optional)', 'cm',
                            min: 30, max: 250, optional: true)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _numericField(
                            _bodyFat, 'Body fat (optional)', '%',
                            min: 2, max: 75, optional: true))
                  ]),
                  const SizedBox(height: 12),
                  const Text(
                      'Health estimates are informational and are not a medical diagnosis.',
                      style: TextStyle(
                          color: HomeUi.mutedText, fontSize: 11, height: 1.4)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: HomeUi.emeraldDark,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        HomeUi.emeraldDark.withOpacity(0.6),
                    disabledForegroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17))),
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check_rounded),
                label: Text(_saving ? 'Saving…' : 'Save profile',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      );

  Widget _section(String title, String subtitle) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(
                color: HomeUi.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(subtitle,
            style: const TextStyle(color: HomeUi.mutedText, fontSize: 12))
      ]);

  Widget _datePicker() => InkWell(
        onTap: () async {
          final now = DateTime.now();
          final chosen = await showDatePicker(
            context: context,
            initialDate: _dob ?? DateTime(now.year - 25, now.month, now.day),
            firstDate: DateTime(1900),
            lastDate: now,
            builder: (context, child) => Theme(
                data: Theme.of(context).copyWith(
                    colorScheme: const ColorScheme.light(
                        primary: HomeUi.emeraldDark,
                        onPrimary: Colors.white,
                        surface: HomeUi.cardSurface,
                        onSurface: HomeUi.textPrimary)),
                child: child!),
          );
          if (chosen != null) setState(() => _dob = chosen);
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: HomeUi.subtleCardDecoration(),
          child: Row(children: [
            const Icon(Icons.cake_outlined, color: HomeUi.mutedText, size: 19),
            const SizedBox(width: 11),
            Expanded(
                child: Text(
                    _dob == null
                        ? 'Date of birth'
                        : '${_dob!.day.toString().padLeft(2, '0')}/${_dob!.month.toString().padLeft(2, '0')}/${_dob!.year}',
                    style: TextStyle(
                        color: _dob == null
                            ? HomeUi.mutedText
                            : HomeUi.textPrimary,
                        fontSize: 14))),
            if (_dob != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: HomeUi.mintBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text('${_age(_dob!)} years',
                    style: const TextStyle(
                        color: HomeUi.emeraldDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ),
            const SizedBox(width: 8),
            const Icon(Icons.calendar_month_outlined,
                color: HomeUi.mutedText, size: 18)
          ]),
        ),
      );

  void _switchHeightUnit(String unit) {
    if (unit == _heightUnit) return;
    final current = double.tryParse(_height.text.trim());
    setState(() {
      _heightUnit = unit;
      if (current != null) {
        if (unit == 'ft') {
          _height.text = (current / 30.48).toStringAsFixed(1);
        } else {
          _height.text = (current * 30.48).toStringAsFixed(0);
        }
      }
    });
  }

  Widget _heightFieldWithUnit() => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _numericField(
              _height,
              'Height',
              _heightUnit,
              min: _heightUnit == 'ft' ? 2.6 : 80,
              max: _heightUnit == 'ft' ? 8.2 : 250,
            ),
          ),
          const SizedBox(width: 10),
          Container(
            height: 56,
            padding: const EdgeInsets.all(4),
            decoration: HomeUi.subtleCardDecoration(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: ['cm', 'ft'].map((unit) {
                final selected = _heightUnit == unit;
                return GestureDetector(
                  onTap: () => _switchHeightUnit(unit),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? HomeUi.emeraldDark : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      unit,
                      style: TextStyle(
                        color: selected ? Colors.white : HomeUi.mutedText,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      );

  Widget _numericField(
          TextEditingController controller, String label, String unit,
          {required double min, required double max, bool optional = false}) =>
      _textField(
        controller,
        label,
        icon: Icons.straighten_rounded,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        suffix: unit,
        validator: (value) {
          final text = value?.trim() ?? '';
          if (text.isEmpty && optional) return null;
          final number = double.tryParse(text);
          if (number == null || number < min || number > max)
            return 'Enter ${min.toInt()}–${max.toInt()} $unit';
          return null;
        },
      );

  Widget _textField(TextEditingController controller, String label,
          {required IconData icon,
          String? suffix,
          bool requiredField = false,
          int? maxLength,
          TextInputType? keyboardType,
          String? Function(String?)? validator}) =>
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLength: maxLength,
        style: const TextStyle(color: HomeUi.textPrimary, fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: HomeUi.mutedText, fontSize: 13),
          prefixIcon: Icon(icon, color: HomeUi.mutedText, size: 19),
          suffixText: suffix,
          suffixStyle: const TextStyle(color: HomeUi.mutedText),
          filled: true,
          fillColor: HomeUi.cardElevated,
          counterText: '',
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: HomeUi.cardBorder)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: HomeUi.cardBorder)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
                  const BorderSide(color: HomeUi.emeraldDark, width: 1.5)),
          errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: HomeUi.coralAccent)),
          focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
                  const BorderSide(color: HomeUi.coralAccent, width: 1.5)),
          errorStyle: const TextStyle(color: HomeUi.coralAccent, fontSize: 10),
        ),
        validator: validator ??
            (value) => requiredField && (value == null || value.trim().isEmpty)
                ? 'Please enter your name'
                : null,
      );

  Widget _dropdown<T>(
          {required String label,
          required T value,
          required List<T> items,
          required String Function(T) labelOf,
          required ValueChanged<T?> onChanged}) =>
      DropdownButtonFormField<T>(
        value: value,
        dropdownColor: HomeUi.cardSurface,
        iconEnabledColor: HomeUi.mutedText,
        style: const TextStyle(color: HomeUi.textPrimary, fontSize: 14),
        decoration: InputDecoration(
            labelText: label,
            labelStyle:
                const TextStyle(color: HomeUi.mutedText, fontSize: 13),
            filled: true,
            fillColor: HomeUi.cardElevated,
            prefixIcon: const Icon(Icons.tune_rounded,
                color: HomeUi.mutedText, size: 19),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: HomeUi.cardBorder)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: HomeUi.cardBorder)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide:
                    const BorderSide(color: HomeUi.emeraldDark, width: 1.5))),
        items: items
            .map((item) =>
                DropdownMenuItem(value: item, child: Text(labelOf(item))))
            .toList(),
        onChanged: onChanged,
      );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_dob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please add your date of birth.')));
      return;
    }
    setState(() => _saving = true);
    final rawHeight = double.parse(_height.text.trim());
    final heightInCm = _heightUnit == 'ft' ? rawHeight * 30.48 : rawHeight;
    final updated = widget.profile.copyWith(
      name: _name.text.trim(),
      dateOfBirth: _dob,
      heightCm: heightInCm,
      heightUnit: _heightUnit,
      currentWeightKg: double.parse(_weight.text),
      targetWeightKg: double.parse(_target.text),
      gender: _gender,
      activityLevel: _activityLevel,
      waistCm: double.tryParse(_waist.text),
      bodyFatPercent: double.tryParse(_bodyFat.text),
      clearWaist: _waist.text.trim().isEmpty,
      clearBodyFat: _bodyFat.text.trim().isEmpty,
    );
    final synced = await ref
        .read(healthProfileProvider.notifier)
        .saveProfile(updated, markTargetCustom: true);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(synced
            ? 'Profile updated.'
            : 'Saved on this device. Cloud sync will retry when available.')));
    Navigator.of(context).pop();
  }
}

int _age(DateTime dob) {
  final now = DateTime.now();
  var age = now.year - dob.year;
  if (now.month < dob.month || (now.month == dob.month && now.day < dob.day))
    age--;
  return age;
}
