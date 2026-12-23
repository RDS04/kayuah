import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/activity.dart';
import '../models/activity_mode.dart';
import '../services/database_helper.dart';
import '../services/settings_service.dart';
import '../services/weather_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_widgets.dart';
import '../widgets/target_weight_sheet.dart';
import 'activity_detail_screen.dart';
import 'live_tracking_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onStartRecording;
  final ActivityMode mode;
  final ValueChanged<ActivityMode> onModeChanged;
  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;

  const HomeScreen({
    super.key,
    required this.onStartRecording,
    required this.mode,
    required this.onModeChanged,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  List<ActivityModel> _activities = [];
  List<DailyStat> _weekStats = [];
  DateTime _selectedDay = dateOnly(DateTime.now());
  bool _loading = true;

  WeatherInfo? _weather;
  bool _weatherLoading = true;
  String? _weatherError;

  static const double weeklyMovementTargetKm = 100;

  @override
  void initState() {
    super.initState();
    reload();
    _loadWeather();
  }

  Future<void> reload() async {
    final results = await Future.wait([
      DatabaseHelper.instance.getAllActivities(),
      const DailyStatsService().loadWeek(DateTime.now()),
    ]);
    if (!mounted) return;
    setState(() {
      _activities = results[0] as List<ActivityModel>;
      _weekStats = results[1] as List<DailyStat>;
      _loading = false;
    });
  }

  Future<void> _loadWeather() async {
    setState(() {
      _weatherLoading = true;
      _weatherError = null;
    });
    try {
      final weather = await WeatherService().fetchPadang();
      if (!mounted) return;
      setState(() {
        _weather = weather;
        _weatherLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _weatherLoading = false;
        _weatherError =
            'Cuaca belum bisa dimuat. Fitur cuaca butuh internet; perekaman dan peta offline tetap jalan.';
      });
    }
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 10) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  DailyStat _statFor(DateTime date) {
    final base = _weekStats.firstWhere(
      (stat) => isSameDay(stat.date, date),
      orElse: () => DailyStat(
        date: date,
        calories: 0,
        steps: 0,
        activeMinutes: 0,
      ),
    );
    if (date.isAfter(dateOnly(DateTime.now()))) return base;

    var calories = 0.0;
    var steps = 0.0;
    var activeMinutes = 0.0;
    for (final activity in _activities) {
      if (activity.isExample || !isSameDay(activity.startTime, date)) {
        continue;
      }
      calories += activity.caloriesForWeight(widget.settings.currentWeightKg);
      steps += activity.mode.estimatedStepsFor(activity.distanceMeters);
      if (!activity.isVehicle) {
        activeMinutes += activity.durationSeconds / 60;
      }
    }
    return base.plus(
      calories: calories,
      steps: steps,
      activeMinutes: activeMinutes,
    );
  }

  Future<void> _openTargetSettings(TargetSection section) async {
    final updated = await showTargetWeightSheet(
      context,
      settings: widget.settings,
      initialSection: section,
    );
    if (updated != null) widget.onSettingsChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final today = dateOnly(DateTime.now());
    final selectedStat = _statFor(_selectedDay);
    final selectedIsFuture = _selectedDay.isAfter(today);

    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    final movementWeek = _activities
        .where((a) => !a.isVehicle && a.startTime.isAfter(weekAgo))
        .toList();
    final movementKm =
        movementWeek.fold<double>(0, (sum, a) => sum + a.distanceMeters) /
            1000;
    final movementSeconds =
        movementWeek.fold<int>(0, (sum, a) => sum + a.durationSeconds);
    final movementProgress =
        (movementKm / weeklyMovementTargetKm).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            KayuhLogo(size: 38),
            SizedBox(width: 10),
            Text('Kayuh'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Target & Berat Badan',
            onPressed: () => _openTargetSettings(TargetSection.kalori),
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: KayuhBackground(
        seed: 0,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                children: [
                  Text(
                    '$_greeting, ${widget.settings.userName.trim().isNotEmpty ? widget.settings.userName.trim() : 'Pesepeda'}',
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Mau bergerak pakai apa hari ini? Rute terekam offline di HP ini.',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  _statisticsCard(
                    selectedStat: selectedStat,
                    selectedIsFuture: selectedIsFuture,
                  ),
                  const SizedBox(height: 14),
                  _weightPlanCard(),
                  const SizedBox(height: 14),
                  KayuhCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionTitle(
                          title: 'Mau bergerak pakai apa?',
                          subtitle:
                              'Pilihan ini tersambung dengan layar Rekam.',
                        ),
                        const SizedBox(height: 12),
                        ModePicker(
                          selected: widget.mode,
                          onChanged: widget.onModeChanged,
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: widget.onStartRecording,
                            icon: const Icon(Icons.play_arrow),
                            label: Text(widget.mode.startLabel),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _weatherCard(),
                  const SizedBox(height: 14),
                  _liveTrackingCard(),
                  const SizedBox(height: 14),
                  KayuhCard(
                    child: Row(
                      children: [
                        SizedBox(
                          width: 88,
                          height: 88,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: movementProgress,
                                strokeWidth: 9,
                                backgroundColor: scheme.outlineVariant,
                                valueColor: const AlwaysStoppedAnimation(
                                  AppColors.forest,
                                ),
                              ),
                              Text(
                                '${(movementProgress * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Target gerak minggu ini',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${formatDecimal(movementKm)} dari '
                                '${weeklyMovementTargetKm.toStringAsFixed(0)} km',
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${movementWeek.length} aktivitas gerak · '
                                '${formatDuration(movementSeconds)}',
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Motor dan mobil tersimpan di Riwayat, tetapi tidak mengisi target gerak.',
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 12,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const SectionTitle(title: 'Aktivitas terakhir'),
                  const SizedBox(height: 10),
                  if (_activities.isEmpty)
                    const KayuhCard(
                      child: Text('Belum ada aktivitas. Mulai bergerak pertamamu!'),
                    ),
                  ..._activities.take(3).map(_activityCard),
                ],
              ),
      ),
    );
  }

  Widget _statisticsCard({
    required DailyStat selectedStat,
    required bool selectedIsFuture,
  }) {
    final settings = widget.settings;
    final calorieFraction = settings.dailyCalorieTarget <= 0
        ? 0.0
        : selectedStat.calories / settings.dailyCalorieTarget;
    final stepsFraction = settings.stepsTarget <= 0
        ? 0.0
        : selectedStat.steps / settings.stepsTarget;
    final activeFraction = settings.activeMinutesTarget <= 0
        ? 0.0
        : selectedStat.activeMinutes / settings.activeMinutesTarget;

    return KayuhCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: SectionTitle(
                  title: 'Statistik',
                  subtitle: 'Ketuk hari, kalori, langkah, atau jam aktif.',
                ),
              ),
              Chip(
                visualDensity: VisualDensity.compact,
                label: Text(
                  isSameDay(_selectedDay, DateTime.now())
                      ? 'Hari ini'
                      : formatDate(_selectedDay),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < _weekStats.length; i++)
                Expanded(child: _dayRing(_weekStats[i])),
            ],
          ),
          const SizedBox(height: 18),
          Center(
            child: SizedBox(
              width: 218,
              height: 218,
              child: CustomPaint(
                painter: _ActivityRingsPainter(
                  fractions: [calorieFraction, stepsFraction, activeFraction],
                  colors: const [
                    AppColors.signOrange,
                    AppColors.leaf,
                    AppColors.river,
                  ],
                  trackColor:
                      Theme.of(context).colorScheme.outlineVariant,
                  future: selectedIsFuture,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const KayuhLogo(size: 44),
                      const SizedBox(height: 5),
                      Text(
                        selectedIsFuture
                            ? 'Belum tiba'
                            : '${(calorieFraction.clamp(0, 1) * 100).round()}%',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                        ),
                      ),
                      Text(
                        selectedIsFuture ? 'cincin kosong' : 'kalori',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ringLegend(
                  icon: Icons.local_fire_department,
                  color: AppColors.signOrange,
                  label: 'Kalori',
                  value:
                      '${formatNumber(selectedStat.calories)} / ${formatNumber(settings.dailyCalorieTarget)} kkal',
                  fraction: calorieFraction,
                  remaining: selectedIsFuture
                      ? 'Hari belum tiba'
                      : _remainingText(
                          settings.dailyCalorieTarget - selectedStat.calories,
                          'kkal lagi',
                        ),
                  onTap: () => _openTargetSettings(TargetSection.kalori),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ringLegend(
                  icon: Icons.directions_walk,
                  color: AppColors.leaf,
                  label: 'Langkah',
                  value:
                      '${formatNumber(selectedStat.steps)} / ${formatNumber(settings.stepsTarget)}',
                  fraction: stepsFraction,
                  remaining: selectedIsFuture
                      ? 'Hari belum tiba'
                      : _remainingText(
                          settings.stepsTarget - selectedStat.steps,
                          'langkah lagi',
                        ),
                  onTap: () => _openTargetSettings(TargetSection.langkah),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ringLegend(
                  icon: Icons.schedule,
                  color: AppColors.river,
                  label: 'Jam aktif',
                  value:
                      '${formatDecimal(selectedStat.activeMinutes / 60)} / ${formatDecimal(settings.activeMinutesTarget / 60)} jam',
                  fraction: activeFraction,
                  remaining: selectedIsFuture
                      ? 'Hari belum tiba'
                      : _remainingText(
                          settings.activeMinutesTarget -
                              selectedStat.activeMinutes,
                          'menit lagi',
                        ),
                  onTap: () => _openTargetSettings(TargetSection.waktu),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            selectedStat.isSample
                ? 'Sebagian angka harian masih data contoh berlabel. Nanti tersinkron dari Redmi Watch 3 lewat Mi Fitness / Health Connect.'
                : 'Langkah dan jam aktif sepanjang hari nantinya tersinkron dari Redmi Watch 3 lewat Mi Fitness / Health Connect.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayRing(DailyStat stat) {
    final settings = widget.settings;
    final selected = isSameDay(stat.date, _selectedDay);
    final future = stat.date.isAfter(dateOnly(DateTime.now()));
    final fullStat = _statFor(stat.date);
    final fractions = [
      settings.dailyCalorieTarget <= 0
          ? 0.0
          : fullStat.calories / settings.dailyCalorieTarget,
      settings.stepsTarget <= 0 ? 0.0 : fullStat.steps / settings.stepsTarget,
      settings.activeMinutesTarget <= 0
          ? 0.0
          : fullStat.activeMinutes / settings.activeMinutesTarget,
    ];
    final labels = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];
    return InkWell(
      onTap: () => setState(() => _selectedDay = dateOnly(stat.date)),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            Text(
              labels[stat.date.weekday - 1],
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: selected
                    ? AppColors.signOrange
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: 38,
              height: 38,
              child: CustomPaint(
                painter: _ActivityRingsPainter(
                  fractions: fractions,
                  colors: const [
                    AppColors.signOrange,
                    AppColors.leaf,
                    AppColors.river,
                  ],
                  trackColor:
                      Theme.of(context).colorScheme.outlineVariant,
                  future: future,
                  strokeWidth: 4.2,
                  gap: 2.2,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${stat.date.day}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                color: selected
                    ? AppColors.signOrange
                    : future
                        ? Theme.of(context).colorScheme.outline
                        : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _remainingText(double remaining, String suffix) {
    if (remaining <= 0) return 'Cincin tertutup';
    return 'Sisa ${formatNumber(remaining)} $suffix';
  }

  Widget _ringLegend({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    required double fraction,
    required String remaining,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                const Icon(Icons.tune, size: 14),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(fontSize: 12, height: 1.3),
            ),
            const SizedBox(height: 3),
            Text(
              '${(fraction.clamp(0, 1) * 100).round()}% · $remaining',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 11,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _weightPlanCard() {
    final settings = widget.settings;
    final weeks = settings.projectedWeeksToTarget;
    return KayuhCard(
      child: InkWell(
        onTap: () => _openTargetSettings(TargetSection.berat),
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.forest.withValues(alpha: 0.14),
              child: const Icon(
                Icons.monitor_weight_outlined,
                color: AppColors.forest,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Rencana berat',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${formatDecimal(settings.currentWeightKg)} kg → '
                    '${formatDecimal(settings.targetWeightKg)} kg · '
                    'perkiraan turun ${formatDecimal(settings.projectedKgPerWeek, digits: 2)} kg/minggu'
                    '${weeks == null ? '' : ' · ±${weeks.ceil()} minggu'}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }

  Widget _weatherCard() {
    final scheme = Theme.of(context).colorScheme;
    final weather = _weather;
    return KayuhCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: SectionTitle(
                  title: 'Cuaca Padang sebelum berangkat',
                  subtitle: 'Open-Meteo · butuh internet',
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang cuaca',
                onPressed: _weatherLoading ? null : _loadWeather,
                icon: _weatherLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_weatherLoading && weather == null)
            const Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 12),
                Text('Memuat cuaca Padang…'),
              ],
            )
          else if (weather == null)
            Text(
              _weatherError ?? 'Cuaca belum tersedia.',
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _weatherIcon(weather.weatherCode),
                  size: 46,
                  color: AppColors.signOrange,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${formatDecimal(weather.temperatureC)}°C · ${weather.conditionLabel}',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Terasa ${formatDecimal(weather.apparentTemperatureC)}°C',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 16,
              runSpacing: 10,
              children: [
                _weatherStat(
                  Icons.umbrella_outlined,
                  'Peluang hujan',
                  '${weather.rainChancePercent}%',
                ),
                _weatherStat(
                  Icons.air,
                  'Angin',
                  '${formatDecimal(weather.windKmh)} km/j',
                ),
                _weatherStat(
                  Icons.water_drop_outlined,
                  'Kelembapan',
                  '${weather.humidityPercent}%',
                ),
                _weatherStat(
                  Icons.wb_sunny_outlined,
                  'UV',
                  formatDecimal(weather.uvIndex),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final hour in weather.hourly)
                    Container(
                      width: 76,
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${hour.time.hour.toString().padLeft(2, '0')}.00',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 5),
                          Icon(
                            _weatherIcon(hour.weatherCode),
                            color: AppColors.signOrange,
                            size: 21,
                          ),
                          const SizedBox(height: 5),
                          Text('${formatDecimal(hour.temperatureC)}°C'),
                          Text(
                            'Hujan ${hour.rainChancePercent}%',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.forest.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.forest.withValues(alpha: 0.28)),
              ),
              child: Text(
                weather.adviceFor(widget.mode),
                style: const TextStyle(height: 1.4, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _weatherIcon(int code) {
    if (code == 0 || code == 1) return Icons.wb_sunny_outlined;
    if (code == 2 || code == 3) return Icons.cloud_outlined;
    if (code >= 95) return Icons.thunderstorm_outlined;
    if (code >= 51) return Icons.umbrella_outlined;
    return Icons.cloud_queue_outlined;
  }

  Widget _weatherStat(IconData icon, String label, String value) {
    return SizedBox(
      width: 138,
      child: Row(
        children: [
          Icon(icon, color: AppColors.river, size: 20),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _liveTrackingCard() {
    final settings = widget.settings;
    return KayuhCard(
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.forest.withValues(alpha: 0.14),
            child: const Icon(Icons.shield_outlined, color: AppColors.forest),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Live tracking keselamatan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 3),
                Text(
                  settings.liveActive
                      ? 'Aktif untuk ${settings.liveRecipient} · ${settings.liveCode}'
                      : 'Bagikan posisi langsung ke keluarga saat bergerak.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LiveTrackingScreen(
                    settings: widget.settings,
                    onSettingsChanged: widget.onSettingsChanged,
                  ),
                ),
              );
            },
            child: Text(settings.liveActive ? 'Lihat' : 'Atur'),
          ),
        ],
      ),
    );
  }

  Widget _activityCard(ActivityModel activity) {
    final energy = activity.isVehicle
        ? 'BBM ±${formatDecimal(activity.fuelLiters, digits: 2)} L'
        : '${formatNumber(activity.caloriesForWeight(widget.settings.currentWeightKg))} kkal';
    return KayuhCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: SizedBox(
          width: 42,
          height: 52,
          child: ClipPath(
            clipper: const DiamondClipper(),
            child: Container(
              color: AppColors.signOrange.withValues(alpha: 0.14),
              alignment: Alignment.center,
              child: ModePictogram(
                mode: activity.mode,
                color: AppColors.signOrange,
                size: 30,
              ),
            ),
          ),
        ),
        title: Text(
          activity.title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '${activity.mode.label} · ${formatDateTime(activity.startTime)}\n'
          '${formatDistance(activity.distanceMeters)} · '
          '${formatDuration(activity.durationSeconds)} · $energy',
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ActivityDetailScreen(
                activity: activity,
                settings: widget.settings,
              ),
            ),
          );
          await reload();
        },
      ),
    );
  }
}

class _ActivityRingsPainter extends CustomPainter {
  final List<double> fractions;
  final List<Color> colors;
  final Color trackColor;
  final bool future;
  final double strokeWidth;
  final double gap;

  const _ActivityRingsPainter({
    required this.fractions,
    required this.colors,
    required this.trackColor,
    required this.future,
    this.strokeWidth = 17,
    this.gap = 7,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    var radius = size.shortestSide / 2 - strokeWidth / 2 - 2;

    if (future) {
      canvas.save();
      canvas.clipPath(
        Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
      );
      final hatchPaint = Paint()
        ..color = trackColor.withValues(alpha: 0.65)
        ..strokeWidth = 1.4;
      for (var x = -size.height; x < size.width + size.height; x += 9) {
        canvas.drawLine(
          Offset(x, size.height),
          Offset(x + size.height, 0),
          hatchPaint,
        );
      }
      canvas.restore();
    }

    for (var i = 0; i < fractions.length; i++) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..color = trackColor.withValues(alpha: future ? 0.45 : 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
      final fraction = future ? 0.0 : fractions[i].clamp(0.0, 1.0);
      if (fraction > 0) {
        canvas.drawArc(
          rect,
          -math.pi / 2,
          math.pi * 2 * fraction,
          false,
          Paint()
            ..color = colors[i]
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeCap = StrokeCap.round,
        );
      }
      radius -= strokeWidth + gap;
    }
  }

  @override
  bool shouldRepaint(_ActivityRingsPainter oldDelegate) =>
      oldDelegate.fractions != fractions ||
      oldDelegate.colors != colors ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.future != future ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.gap != gap;
}
