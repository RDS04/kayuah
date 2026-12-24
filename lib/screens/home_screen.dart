import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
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
import 'share_studio_screen.dart';

part 'home_stats_cards.dart';
part 'home_secondary_cards.dart';
part 'home_feed_cards.dart';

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
  final Set<int> _likedIds = <int>{};

  WeatherInfo? _weather;
  bool _weatherLoading = true;
  String? _weatherError;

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
  void _updateState(VoidCallback fn) => setState(fn);


  @override
  Widget build(BuildContext context) {
    final today = dateOnly(DateTime.now());
    final selectedStat = _statFor(_selectedDay);
    final selectedIsFuture = _selectedDay.isAfter(today);

    int? bestDistanceId;
    double bestDistance = -1;
    for (final a in _activities) {
      if (a.distanceMeters > bestDistance) {
        bestDistance = a.distanceMeters;
        bestDistanceId = a.id;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            KayuhLogo(size: 32),
            SizedBox(width: 10),
            Text(
              'KAYUH',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Mulai Rekam Rute',
            onPressed: widget.onStartRecording,
            icon: const Icon(Icons.add_box_outlined),
          ),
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
            : RefreshIndicator(
                onRefresh: () async {
                  await reload();
                  await _loadWeather();
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  children: [
                    _statisticsCard(
                      selectedStat: selectedStat,
                      selectedIsFuture: selectedIsFuture,
                    ),
                    const SizedBox(height: 14),
                    _weatherCard(),
                    const SizedBox(height: 18),
                    if (_activities.isEmpty)
                      _emptyFeedCard()
                    else
                      ..._activities.take(10).map(
                            (a) => _stravaFeedCard(
                              a,
                              isBestDistance:
                                  a.id != null && a.id == bestDistanceId,
                            ),
                          ),
                  ],
                ),
              ),
      ),
    );
  }

}
