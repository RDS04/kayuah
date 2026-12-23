import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/activity_mode.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'kayuh_widgets.dart';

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
      error = 'Berat badan sekarang perlu diisi antara 30–300 kg.';
    }
    if (targetWeight < 30 || targetWeight > 300) {
      error = 'Berat target perlu diisi antara 30–300 kg.';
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final aggressive = _dailyCalories > 1000;
    final veryAggressive = _dailyCalories > 2000;
    final weeks = _weeksToTarget;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.94,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: KayuhBackground(
        seed: 1,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: scheme.outline,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
              child: Row(
                children: [
                  const KayuhLogo(size: 42),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Target & Berat Badan',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text('Atur cincin dan rencana turun beratmu'),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                children: [
                  _sectionCard(
                    section: TargetSection.kalori,
                    title: 'Target kalori terbakar',
                    icon: Icons.local_fire_department,
                    color: AppColors.signOrange,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(value: false, label: Text('Per hari')),
                            ButtonSegment(value: true, label: Text('Per minggu')),
                          ],
                          selected: {_weekly},
                          onSelectionChanged: (value) {
                            setState(() => _weekly = value.first);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _calorieController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.,]'),
                            ),
                          ],
                          decoration: InputDecoration(
                            labelText: _weekly
                                ? 'Target kkal per minggu'
                                : 'Target kkal per hari',
                            suffixText: 'kkal',
                            prefixIcon: const Icon(
                              Icons.local_fire_department_outlined,
                            ),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Setara ${formatNumber(_dailyCalories)} kkal/hari · '
                          '${formatNumber(_weeklyCalories)} kkal/minggu. '
                          'Rentang aktif yang lebih realistis biasanya 400–800 kkal/hari.',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                        if (aggressive) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.signOrange.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.signOrange.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(
                                      Icons.warning_amber_rounded,
                                      color: AppColors.signOrange,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Target ini terlalu agresif',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  veryAggressive
                                      ? 'Membakar ${formatNumber(_dailyCalories)} kkal setiap hari tidak realistis dan bisa membuatmu cepat menyerah. Bila maksudmu ${formatNumber(_calorieValue)} kkal per minggu, ubah periodenya.'
                                      : 'Target di atas 1.000 kkal/hari berat dipertahankan. Turunkan bertahap agar cincin tetap bisa tertutup.',
                                ),
                                if (!_weekly && _calorieValue > 2000)
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton.icon(
                                      onPressed: _convertToWeekly,
                                      icon: const Icon(Icons.swap_horiz),
                                      label: Text(
                                        'Ubah jadi ${formatNumber(_calorieValue)} kkal/minggu',
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionCard(
                    section: TargetSection.langkah,
                    title: 'Target langkah',
                    icon: Icons.directions_walk,
                    color: AppColors.leaf,
                    child: TextField(
                      controller: _stepsController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Langkah per hari',
                        suffixText: 'langkah',
                        prefixIcon: Icon(Icons.directions_walk),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionCard(
                    section: TargetSection.waktu,
                    title: 'Target waktu aktif',
                    icon: Icons.schedule,
                    color: AppColors.river,
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _hoursController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Jam',
                              suffixText: 'jam',
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _minutesController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Menit',
                              suffixText: 'mnt',
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionCard(
                    section: TargetSection.berat,
                    title: 'Berat badan',
                    icon: Icons.monitor_weight_outlined,
                    color: AppColors.forest,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _currentWeightController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'[0-9.,]'),
                                  ),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Berat sekarang',
                                  suffixText: 'kg',
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _targetWeightController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'[0-9.,]'),
                                  ),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Berat target',
                                  suffixText: 'kg',
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _applyExample,
                            icon: const Icon(Icons.lightbulb_outline),
                            label: const Text(
                              'Contoh: 120 kg · 7.000 kkal/minggu',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  KayuhCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionTitle(
                          title: 'Perkiraan turun berat',
                          subtitle:
                              'Patokan 1 kg lemak ≈ 7.700 kkal defisit. Ini perkiraan, bukan janji medis.',
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _projectionBox(
                                'Per minggu',
                                '${formatDecimal(_kgPerWeek, digits: 2)} kg',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _projectionBox(
                                'Per bulan',
                                '${formatDecimal(_kgPerMonth, digits: 1)} kg',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _projectionBox(
                                'Target tercapai',
                                weeks == null
                                    ? '-'
                                    : '±${weeks.ceil()} minggu',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_weightToLose > 0)
                          Text(
                            'Dari ${formatDecimal(_currentWeight)} kg ke '
                            '${formatDecimal(_targetWeight)} kg berarti turun '
                            '${formatDecimal(_weightToLose)} kg. Bila target bakar tercapai terus dan makan berada di kebutuhan pemeliharaan, perkiraannya '
                            '${weeks == null ? '-' : '±${formatDecimal(weeks, digits: 1)} minggu'}.',
                          )
                        else
                          const Text(
                            'Berat targetmu sama atau lebih tinggi dari berat sekarang, jadi belum ada perkiraan penurunan.',
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  KayuhCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionTitle(
                          title: 'Cara jalaninnya',
                          subtitle:
                              'Pilih gerak yang paling sanggup kamu ulang setiap minggu.',
                        ),
                        const SizedBox(height: 12),
                        _guidanceRow(
                          ActivityMode.sepeda,
                          'Sepeda',
                          '${_minutesForMode(ActivityMode.sepeda)} menit/hari',
                        ),
                        _guidanceRow(
                          ActivityMode.jalan,
                          'Jalan cepat',
                          '${_minutesForMode(ActivityMode.jalan)} menit/hari',
                        ),
                        _guidanceRow(
                          ActivityMode.lari,
                          'Lari',
                          '${_minutesForMode(ActivityMode.lari)} menit/hari',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Boleh dibagi: misalnya target mingguan dibagi 5 hari aktif, '
                          'sekitar ${formatNumber(_weeklyCalories / 5)} kkal per sesi, lalu 2 hari lebih ringan. '
                          'Jaga makan sedikit di bawah kebutuhan, cukup protein dan tidur. '
                          'Timbang 3–4 kali seminggu pada jam yang sama, lalu lihat rata-rata mingguan—bukan angka satu hari.',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    MaterialBanner(
                      content: Text(_error!),
                      actions: [
                        TextButton(
                          onPressed: () => setState(() => _error = null),
                          child: const Text('Tutup'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check),
                  label: const Text('Simpan target'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({
    required TargetSection section,
    required String title,
    required IconData icon,
    required Color color,
    required Widget child,
  }) {
    final highlighted = widget.initialSection == section;
    return KayuhCard(
      color: highlighted
          ? color.withValues(
              alpha: Theme.of(context).brightness == Brightness.dark ? 0.16 : 0.07,
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: color.withValues(alpha: 0.15),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (highlighted) ...[
                const Spacer(),
                const Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text('Dipilih'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _projectionBox(String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.signOrange.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.signOrange.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: AppColors.signOrange,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _guidanceRow(ActivityMode mode, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          ModePictogram(
            mode: mode,
            color: AppColors.signOrange,
            size: 34,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}
