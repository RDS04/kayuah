import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/activity_mode.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'kayuh_widgets.dart';

part 'target_weight_content.dart';
part 'target_weight_helpers.dart';
enum TargetSection { kalori, langkah, waktu, berat }

/// Membuka pengaturan Target & Berat Badan.
/// Mengembalikan pengaturan baru bila pengguna menekan Simpan.
Future<AppSettings?> showTargetWeightSheet(
  BuildContext context, {
  required AppSettings settings,
  TargetSection initialSection = TargetSection.kalori,
}) {
  return showModalBottomSheet<AppSettings>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _TargetWeightSheet(
      settings: settings,
      initialSection: initialSection,
    ),
  );
}

class _TargetWeightSheet extends StatefulWidget {
  final AppSettings settings;
  final TargetSection initialSection;

  const _TargetWeightSheet({
    required this.settings,
    required this.initialSection,
  });

  @override
  State<_TargetWeightSheet> createState() => _TargetWeightSheetState();
}

class _TargetWeightSheetState extends State<_TargetWeightSheet> {
  late final TextEditingController _calorieController;
  late final TextEditingController _stepsController;
  late final TextEditingController _hoursController;
  late final TextEditingController _minutesController;
  late final TextEditingController _currentWeightController;
  late final TextEditingController _targetWeightController;
  late bool _weekly;
  String? _error;

  @override
  void initState() {
    super.initState();
    final s = widget.settings;
    _weekly = s.calorieTargetWeekly;
    _calorieController = TextEditingController(
      text: _numberText(s.calorieTargetValue),
    );
    _stepsController = TextEditingController(text: '${s.stepsTarget}');
    _hoursController =
        TextEditingController(text: '${s.activeMinutesTarget ~/ 60}');
    _minutesController =
        TextEditingController(text: '${s.activeMinutesTarget % 60}');
    _currentWeightController =
        TextEditingController(text: _numberText(s.currentWeightKg));
    _targetWeightController =
        TextEditingController(text: _numberText(s.targetWeightKg));
  }

  String _numberText(double value) {
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toStringAsFixed(1).replaceAll('.', ',');
  }

  double _parseDouble(TextEditingController controller) {
    return double.tryParse(
          controller.text.trim().replaceAll('.', '').replaceAll(',', '.'),
        ) ??
        0;
  }

  int _parseInt(TextEditingController controller) {
    return int.tryParse(controller.text.trim().replaceAll('.', '')) ?? 0;
  }

  double get _calorieValue => _parseDouble(_calorieController);
  double get _dailyCalories => _weekly ? _calorieValue / 7 : _calorieValue;
  double get _weeklyCalories => _weekly ? _calorieValue : _calorieValue * 7;
  double get _currentWeight => _parseDouble(_currentWeightController);
  double get _targetWeight => _parseDouble(_targetWeightController);
  double get _kgPerWeek => _weeklyCalories / 7700;
  double get _kgPerMonth => _dailyCalories * 30.44 / 7700;
  double get _weightToLose => _currentWeight - _targetWeight;
  double? get _weeksToTarget {
    if (_weightToLose <= 0 || _kgPerWeek <= 0) return null;
    return _weightToLose / _kgPerWeek;
  }

  int _minutesForMode(ActivityMode mode) {
    if (_currentWeight <= 0 || _dailyCalories <= 0) return 0;
    final kcalPerMinute = mode.met * _currentWeight / 60;
    return (_dailyCalories / kcalPerMinute).ceil();
  }

  void _applyExample() {
    setState(() {
      _weekly = true;
      _calorieController.text = '7000';
      _currentWeightController.text = '120';
      _targetWeightController.text = '110';
      _error = null;
    });
  }

  void _convertToWeekly() {
    setState(() {
      _weekly = true;
      _error = null;
    });
  }

  void _save() {
    final calorie = _calorieValue;
    final steps = _parseInt(_stepsController);
    final activeMinutes =
        _parseInt(_hoursController) * 60 + _parseInt(_minutesController);
    final currentWeight = _currentWeight;
    final targetWeight = _targetWeight;

    String? error;
    if (calorie <= 0) error = 'Target kalori harus lebih dari 0.';
    if (steps <= 0) error = 'Target langkah harus lebih dari 0.';
    if (activeMinutes <= 0) error = 'Target waktu aktif harus lebih dari 0.';
    if (currentWeight < 30 || currentWeight > 300) {
      error = 'Berat badan sekarang perlu diisi antara 30â€“300 kg.';
    }
    if (targetWeight < 30 || targetWeight > 300) {
      error = 'Berat target perlu diisi antara 30â€“300 kg.';
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }

    Navigator.of(context).pop(
      widget.settings.copyWith(
        calorieTargetValue: calorie,
        calorieTargetWeekly: _weekly,
        stepsTarget: steps,
        activeMinutesTarget: activeMinutes,
        currentWeightKg: currentWeight,
        targetWeightKg: targetWeight,
      ),
    );
  }

  @override
  void dispose() {
    _calorieController.dispose();
    _stepsController.dispose();
    _hoursController.dispose();
    _minutesController.dispose();
    _currentWeightController.dispose();
    _targetWeightController.dispose();
    super.dispose();
  }

  void _updateState(VoidCallback fn) => setState(fn);

  @override
  Widget build(BuildContext context) => _buildSheetBody(context);
}
