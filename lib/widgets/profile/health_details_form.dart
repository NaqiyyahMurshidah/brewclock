import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/user_profile.dart';
import '../../services/sleep/sleep_predictor.dart';
import '../common/selection_card.dart';

const Color _cardColor = Color(0xFF30261F);
const Color _accentColor = Color(0xFFD8B17B);
const Color _backgroundColor = Color(0xFF1A1411);

/// The 7 questions the sleep prediction model needs.
/// Shows [initial] answers, and calls [onSave] with the new answers.
class HealthDetailsForm extends StatefulWidget {
  final UserProfile initial;
  final Future<void> Function(UserProfile profile) onSave;

  const HealthDetailsForm({
    super.key,
    required this.initial,
    required this.onSave,
  });

  @override
  State<HealthDetailsForm> createState() => _HealthDetailsFormState();
}

class _HealthDetailsFormState extends State<HealthDetailsForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _age;
  late final TextEditingController _height;
  late final TextEditingController _weight;
  late final TextEditingController _activity;

  Gender? _gender;
  StressLevel? _stress;
  bool? _smoker;
  SleepQuality? _sleepQuality;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    _age = TextEditingController(text: _text(p.age));
    _height = TextEditingController(text: _text(p.heightCm));
    _weight = TextEditingController(text: _text(p.weightKg));
    _activity = TextEditingController(text: _text(p.activityHours));
    _gender = p.gender;
    _stress = p.stressLevel;
    _smoker = p.smoker;
    _sleepQuality = p.sleepQuality;

    // Update the BMI line while typing
    _height.addListener(_refresh);
    _weight.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    _activity.dispose();
    super.dispose();
  }

  // 22.0 -> "22", 162.5 -> "162.5", null -> ""
  static String _text(num? value) {
    if (value == null) return "";
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toString();
  }

  static double? _number(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  /// Empty is allowed (not answered). Otherwise it must be inside [min]-[max].
  String? Function(String?) _range(double min, double max, String unit) {
    return (value) {
      if (value == null || value.trim().isEmpty) return null;
      final number = _number(value);
      if (number == null) return "Enter a number";
      if (number < min || number > max) {
        return "Between ${_text(min)} and ${_text(max)} $unit";
      }
      return null;
    };
  }

  UserProfile _currentAnswers() {
    return UserProfile(
      age: _number(_age.text)?.round(),
      gender: _gender,
      heightCm: _number(_height.text),
      weightKg: _number(_weight.text),
      stressLevel: _stress,
      activityHours: _number(_activity.text),
      smoker: _smoker,
      sleepQuality: _sleepQuality,
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      await widget.onSave(_currentAnswers());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Health details saved")),
      );
    } catch (error) {
      debugPrint("SAVE HEALTH DETAILS ERROR: $error");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to save health details")),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double? bmi = _currentAnswers().bmi;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            "Used to predict your sleep. Leave a question empty if you "
            "prefer not to answer; a typical value is used instead.",
            style: TextStyle(color: Colors.white60, fontSize: 13),
          ),

          const SizedBox(height: 20),

          _NumberField(
            label: "Age",
            suffix: "years",
            controller: _age,
            validator: _range(10, 100, "years"),
            decimals: false,
          ),

          const _Question("Gender"),
          _ChoiceGroup<Gender>(
            options: const {
              Gender.male: "Male",
              Gender.female: "Female",
              Gender.other: "Other",
            },
            selected: _gender,
            onChanged: (value) => setState(() => _gender = value),
          ),

          const SizedBox(height: 18),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _NumberField(
                  label: "Height",
                  suffix: "cm",
                  controller: _height,
                  validator: _range(100, 250, "cm"),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _NumberField(
                  label: "Weight",
                  suffix: "kg",
                  controller: _weight,
                  validator: _range(25, 300, "kg"),
                ),
              ),
            ],
          ),

          Text(
            bmi == null
                ? "BMI: enter height and weight"
                : "BMI: ${bmi.toStringAsFixed(1)}",
            style: const TextStyle(color: Colors.white54, fontSize: 13),
          ),

          const _Question("Stress level"),
          _ChoiceGroup<StressLevel>(
            options: const {
              StressLevel.low: "Low",
              StressLevel.medium: "Medium",
              StressLevel.high: "High",
            },
            selected: _stress,
            onChanged: (value) => setState(() => _stress = value),
          ),

          const SizedBox(height: 18),

          _NumberField(
            label: "Exercise per week",
            suffix: "hours",
            controller: _activity,
            validator: _range(0, 40, "hours"),
          ),

          const _Question("Do you smoke?"),
          _ChoiceGroup<bool>(
            options: const {false: "No", true: "Yes"},
            selected: _smoker,
            onChanged: (value) => setState(() => _smoker = value),
          ),

          const _Question("How well do you usually sleep?"),
          _ChoiceGroup<SleepQuality>(
            options: const {
              SleepQuality.poor: "Poor",
              SleepQuality.fair: "Fair",
              SleepQuality.good: "Good",
              SleepQuality.excellent: "Excellent",
            },
            selected: _sleepQuality,
            onChanged: (value) => setState(() => _sleepQuality = value),
          ),

          const SizedBox(height: 28),

          SizedBox(
            height: 55,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: _accentColor,
                foregroundColor: _backgroundColor,
                disabledBackgroundColor: _accentColor.withValues(alpha: 0.5),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 23,
                      height: 23,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _backgroundColor,
                      ),
                    )
                  : const Text(
                      "Save Health Details",
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Question extends StatelessWidget {
  final String text;
  const _Question(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  final String label;
  final String suffix;
  final TextEditingController controller;
  final String? Function(String?) validator;
  final bool decimals;

  const _NumberField({
    required this.label,
    required this.suffix,
    required this.controller,
    required this.validator,
    this.decimals = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: TextInputType.numberWithOptions(decimal: decimals),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            decimals ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]'),
          ),
        ],
        style: const TextStyle(color: Colors.white, fontSize: 16),
        cursorColor: _accentColor,
        decoration: InputDecoration(
          labelText: label,
          suffixText: suffix,
          labelStyle: const TextStyle(color: Colors.white60),
          suffixStyle: const TextStyle(color: Colors.white54),
          filled: true,
          fillColor: _cardColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: _accentColor, width: 2),
          ),
        ),
      ),
    );
  }
}

/// A row of SelectionCards; up to 3 per row, 4 options become 2 rows of 2.
/// Tapping the selected option again clears it (not answered).
class _ChoiceGroup<T> extends StatelessWidget {
  final Map<T, String> options;
  final T? selected;
  final ValueChanged<T?> onChanged;

  const _ChoiceGroup({
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const double spacing = 10;
    final int perRow = options.length <= 3 ? options.length : 2;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width =
            (constraints.maxWidth - spacing * (perRow - 1)) / perRow;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final entry in options.entries)
              SizedBox(
                width: width,
                child: SelectionCard(
                  label: entry.value,
                  selected: entry.key == selected,
                  onTap: () =>
                      onChanged(entry.key == selected ? null : entry.key),
                ),
              ),
          ],
        );
      },
    );
  }
}
