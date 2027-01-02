import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity.dart';
import '../models/activity_mode.dart';
import '../services/app_update_service.dart';
import '../services/auth_service.dart';
import '../services/database_helper.dart';
import '../services/kayuh_ble_service.dart';
import '../services/mapbox_config.dart';
import '../services/offline_tile_provider.dart';
import '../services/settings_service.dart';
import '../services/social_service.dart';
import '../services/step_monitor_service.dart';
import '../services/weather_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/animasi_target_tercapai.dart';
import '../widgets/kayuh_widgets.dart';
import '../widgets/target_weight_sheet.dart';
import 'activity_detail_screen.dart';
import 'kayuh_device_screen.dart';
import 'messages_screen.dart';
import 'share_studio_screen.dart';
import 'user_profile_screen.dart';

part 'home_stats_cards.dart';
part 'home_secondary_cards.dart';
part 'home_feed_cards.dart';
part 'home_update_banner.dart';
part 'home_social_strip.dart';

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

class HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  List<ActivityModel> _activities = [];
  List<DailyStat> _weekStats = [];
  List<FollowerNotification> _followers = [];
  List<StoredMessage> _storedMessages = [];
  DateTime? _lastRecordedBleConnect;
  DateTime _selectedDay = dateOnly(DateTime.now());
  bool _loading = true;
  bool _perangkatTerhubung = false;
  BackgroundStepStats _bgStepStats = const BackgroundStepStats();
  final Set<int> _likedIds = <int>{};
  late final AnimationController _healthSweepController;

  static const String _targetAnimDateKey = 'kayuah_target_anim_date_v1';

  WeatherInfo? _weather;
  bool _weatherLoading = true;
  String? _weatherError;

  @override
  void initState() {
    super.initState();
    _healthSweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );
    reload();
    _loadWeather();
    KayuhBleService.instance.addListener(_onBleChanged);
    AppUpdateService.instance.addListener(_onUpdateChanged);
    unawaited(SocialService.instance.load(
      baseUrl: widget.settings.apiBaseUrl,
      userId: widget.settings.userId,
    ));
    unawaited(AppUpdateService.instance.checkForUpdate(silent: true));
    unawaited(StepMonitorService.instance.startMonitor());
  }

  String? _shownUpdatePopupVersion;

  void _onUpdateChanged() {
    final update = AppUpdateService.instance.availableUpdate;
    if (update == null || !mounted) return;
    if (_shownUpdatePopupVersion == update.version) return;
    _shownUpdatePopupVersion = update.version;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showUpdatePopupDialog();
    });
  }

  void _onBleChanged() {
    final ble = KayuhBleService.instance;
    if (ble.isConnected &&
        ble.connectedAt != null &&
        ble.connectedAt != _lastRecordedBleConnect) {
      _lastRecordedBleConnect = ble.connectedAt;
      final t = ble.connectedAt!;
      final hh = t.hour.toString().padLeft(2, '0');
      final mm = t.minute.toString().padLeft(2, '0');
      final title = 'Perangkat ${ble.deviceName} Terhubung';
      final body =
          'Terhubung pada jam $hh:$mm. Baterai ${ble.batteryPercent ?? 100}% · Sinyal ${ble.rssiDbm ?? '-'} dBm.';
      unawaited(DatabaseHelper.instance.insertMessage(
        type: 'device_connected',
        title: title,
        body: body,
        createdAt: t,
      ));
      if (widget.settings.userId > 0) {
        unawaited(const AuthService().saveMessage(
          baseUrl: widget.settings.apiBaseUrl,
          userId: widget.settings.userId,
          type: 'device_connected',
          title: title,
          body: body,
        ));
      }
    }
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.userId != widget.settings.userId) {
      DatabaseHelper.instance.activeUserId = widget.settings.userId;
      setState(() {
        _activities = [];
        _weekStats = [];
        _bgStepStats = const BackgroundStepStats();
        _followers = [];
        _storedMessages = [];
        _loading = true;
      });
      unawaited(reload());
      return;
    }
    if (oldWidget.settings.dailyCalorieTarget !=
        widget.settings.dailyCalorieTarget) {
      unawaited(_checkDailyCalorieCelebration());
    }
  }

  @override
  void dispose() {
    AppUpdateService.instance.removeListener(_onUpdateChanged);
    KayuhBleService.instance.removeListener(_onBleChanged);
    _healthSweepController.dispose();
    super.dispose();
  }

  double _animatedTrackFraction(double target) {
    final clamped = target.clamp(0.0, 1.0);
    final t = _healthSweepController.value;
    if (t <= 0.48) {
      return Curves.easeInOutSine.transform((t / 0.48).clamp(0.0, 1.0));
    }
    if (t <= 0.56) {
      return 1.0;
    }
    final back =
        Curves.easeInOutCubic.transform(((t - 0.56) / 0.44).clamp(0.0, 1.0));
    return 1.0 + (clamped - 1.0) * back;
  }

  Future<void> reload() async {
    unawaited(SocialService.instance.load(
      baseUrl: widget.settings.apiBaseUrl,
      userId: widget.settings.userId,
    ));
    final results = await Future.wait([
      DatabaseHelper.instance.syncAndLoadActivities(
        baseUrl: widget.settings.apiBaseUrl,
        userId: widget.settings.userId,
      ),
      const DailyStatsService().loadWeek(
        DateTime.now(),
        userId: widget.settings.userId,
      ),
      DatabaseHelper.instance.getMessages(),
      if (widget.settings.userId > 0)
        const AuthService().fetchFollowProfile(
          baseUrl: widget.settings.apiBaseUrl,
          userId: widget.settings.userId,
        )
      else
        Future<Map<String, dynamic>?>.value(null),
      if (widget.settings.userId > 0)
        const AuthService().fetchMessages(
          baseUrl: widget.settings.apiBaseUrl,
          userId: widget.settings.userId,
        )
      else
        Future<Map<String, dynamic>?>.value(null),
    ]);
    final bgStats = await StepMonitorService.instance.fetchTodayStats(
      userId: widget.settings.userId,
    );
    if (!mounted) return;
    final localMsgs = results[2] as List<Map<String, dynamic>>;
    final followData = results[3] as Map<String, dynamic>?;
    final msgData = results[4] as Map<String, dynamic>?;
    final rawFollowers = (followData?['followers'] as List?) ?? const [];
    final rawRemoteMsgs = (msgData?['messages'] as List?) ?? const [];
    setState(() {
      _bgStepStats = bgStats;
      _activities = results[0] as List<ActivityModel>;
      _weekStats = results[1] as List<DailyStat>;
      _followers = rawFollowers
          .map((e) =>
              FollowerNotification.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      _storedMessages = rawRemoteMsgs.isNotEmpty
          ? rawRemoteMsgs
              .map((e) =>
                  StoredMessage.fromMap(Map<String, dynamic>.from(e as Map)))
              .toList()
          : localMsgs.map(StoredMessage.fromMap).toList();
      _loading = false;
    });
    _healthSweepController.forward(from: 0);
    unawaited(_checkDailyCalorieCelebration());
  }

  /// Putar animasi sekali per hari tepat saat kalori hari ini mencapai target.
  Future<void> _checkDailyCalorieCelebration() async {
    final target = widget.settings.dailyCalorieTarget.round();
    if (target <= 0 || _weekStats.isEmpty) return;
    final today = dateOnly(DateTime.now());
    final todayStat = _statFor(today);
    if (todayStat.calories < target) return;

    final prefs = await SharedPreferences.getInstance();
    final todayKey = 'u${widget.settings.userId}_${today.year}-${today.month}-${today.day}';
    if (prefs.getString(_targetAnimDateKey) == todayKey) return;
    await prefs.setString(_targetAnimDateKey, todayKey);
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      KayuahAnimasiTarget.tampilkan(
        context,
        kalori: todayStat.calories.round(),
        target: target,
      );
    });
  }

  Future<void> _loadWeather() async {
    setState(() {
      _weatherLoading = true;
      _weatherError = null;
    });
    try {
      final weather = await WeatherService().fetchCurrentLocationWeather();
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
    final today = dateOnly(DateTime.now());
    if (date.isAfter(today)) {
      return DailyStat(date: date, calories: 0, steps: 0, activeMinutes: 0);
    }

    var calories = 0.0;
    var steps = 0.0;
    var activeMinutes = 0.0;
    for (final activity in _activities) {
      if (activity.isExample || !isSameDay(activity.startTime, date)) {
        continue;
      }
      calories += activity.caloriesForWeight(widget.settings.currentWeightKg);
      steps += activity.mode.estimatedStepsFor(activity.distanceMeters);
      activeMinutes += activity.durationSeconds / 60;
    }

    if (isSameDay(date, today) && _bgStepStats.steps > 0) {
      final extraSteps = math.max(0.0, _bgStepStats.steps - steps);
      steps = math.max(steps, _bgStepStats.steps.toDouble());
      if (extraSteps > 0) {
        calories += extraSteps * 0.04;
        activeMinutes += extraSteps / 100.0;
      }
    }

    return DailyStat(
      date: date,
      calories: calories,
      steps: steps,
      activeMinutes: activeMinutes,
    );
  }

  double _recordedAvgSpeedKmh(DateTime date) {
    if (date.isAfter(dateOnly(DateTime.now()))) return 0;
    var totalDistance = 0.0;
    var totalSeconds = 0;
    for (final activity in _activities) {
      if (activity.isExample || !isSameDay(activity.startTime, date)) {
        continue;
      }
      totalDistance += activity.distanceMeters;
      totalSeconds += activity.durationSeconds;
    }
    if (totalSeconds <= 0) return 0;
    return totalDistance / totalSeconds * 3.6;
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
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        title: const Row(
          children: [
            KayuhLogo(size: 30),
            SizedBox(width: 8),
            Text(
              'KAYUAH',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: KayuhMessageButton(
              unreadCount: _storedMessages.isNotEmpty
                  ? _storedMessages.where((m) => !m.isRead).length
                  : (_activities.length + _followers.length),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MessagesScreen(
                      activities: _activities,
                      userName: widget.settings.userName,
                      followers: _followers,
                      storedMessages: _storedMessages,
                      userId: widget.settings.userId,
                      apiBaseUrl: widget.settings.apiBaseUrl,
                    ),
                  ),
                );
                if (mounted) unawaited(reload());
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: KayuhDeviceButton(
              connected: _perangkatTerhubung,
              onConnectionChanged: (terhubung) {
                setState(() => _perangkatTerhubung = terhubung);
              },
            ),
          ),
          IconButton(
            tooltip: 'Mulai Rekam Rute',
            onPressed: widget.onStartRecording,
            icon: const Icon(Icons.add),
          ),
          IconButton(
            tooltip: 'Target & Berat Badan',
            onPressed: () => _openTargetSettings(TargetSection.kalori),
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                await reload();
                await _loadWeather();
              },
              child: ListView(
                padding: const EdgeInsets.only(bottom: 28),
                children: [
                  _updateOfferBanner(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: _statisticsCard(
                      selectedStat: selectedStat,
                      selectedIsFuture: selectedIsFuture,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _weatherCard(),
                  ),
                  const SizedBox(height: 14),
                  _friendsCarousel(),
                  _followedFeedSection(),
                  const SizedBox(height: 14),
                  Container(
                    height: 8,
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: 0.55),
                  ),
                  if (_activities.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: _emptyFeedCard(),
                    )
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
    );
  }

}
