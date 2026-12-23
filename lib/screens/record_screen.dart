import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/activity_mode.dart';
import '../services/auth_service.dart';
import '../services/database_helper.dart';
import '../services/recording_controller.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_widgets.dart';
import '../widgets/stat_tile.dart';
import 'activity_detail_screen.dart';
import 'live_tracking_screen.dart';

class RecordScreen extends StatefulWidget {
  final ActivityMode mode;
  final ValueChanged<ActivityMode> onModeChanged;
  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;
  final VoidCallback? onSaved;

  const RecordScreen({
    super.key,
    required this.mode,
    required this.onModeChanged,
    required this.settings,
    required this.onSettingsChanged,
    this.onSaved,
  });

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen>
    with WidgetsBindingObserver {
  final RecordingController _controller = RecordingController();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  final MapController _mapController = MapController();

  bool _followPosition = true;
  bool _isFullScreen = false;
  bool _satelliteMode = false;
  double _sheetExtent = 0.54;
  double _pulsePhase = 0.0;
  Timer? _pulseTimer;

  static const LatLng _padang = LatLng(-0.9492, 100.3543);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.mode = widget.mode;
    _configureController();
    _controller.addListener(_followMap);
    _restoreOrLoadPosition();
    _pulseTimer = Timer.periodic(const Duration(milliseconds: 90), (_) {
      if (!mounted) return;
      setState(() => _pulsePhase = (_pulsePhase + 0.08) % 1.0);
    });
  }

  Future<void> _restoreOrLoadPosition() async {
    final restored = await _controller.restorePendingSession();
    await _controller.loadCurrentPosition();
    if (restored && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Perekaman sebelumnya dilanjutkan otomatis hingga tombol Stop ditekan.',
          ),
        ),
      );
    }
  }

  IconData _iconForMode(ActivityMode mode) => switch (mode) {
        ActivityMode.sepeda => Icons.directions_bike,
        ActivityMode.lari => Icons.directions_run,
        ActivityMode.jalan => Icons.directions_walk,
        ActivityMode.motor => Icons.two_wheeler,
        ActivityMode.mobil => Icons.directions_car,
      };

  @override
  void didUpdateWidget(RecordScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_controller.isActive && _controller.mode != widget.mode) {
      _controller.setMode(widget.mode);
    }
    _configureController();
  }

  void _configureController() {
    _controller.configure(
      autoPause: widget.settings.autoPauseEnabled,
      voice: false,
      voiceInterval: widget.settings.voiceIntervalMeters,
      weight: widget.settings.currentWeightKg,
    );
  }

  void _followMap() {
    if (!_followPosition) return;
    final position = _controller.currentPosition;
    if (position == null) return;
    try {
      _mapController.move(
        LatLng(position.latitude, position.longitude),
        _mapController.camera.zoom,
      );
    } catch (_) {
      // Peta mungkin belum selesai dibuat pada frame pertama.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      if (_controller.isActive) {
        _controller.persistNow();
      }
    } else if (state == AppLifecycleState.resumed) {
      _followMap();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulseTimer?.cancel();
    _controller.removeListener(_followMap);
    _controller.dispose();
    _sheetController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  List<LatLng> get _routePoints =>
      _controller.points.map((p) => LatLng(p.lat, p.lng)).toList();

  LatLng get _currentLatLng {
    final position = _controller.currentPosition;
    if (position != null) {
      return LatLng(position.latitude, position.longitude);
    }
    final route = _routePoints;
    return route.isNotEmpty ? route.last : _padang;
  }

  String get _guidanceTitle {
    return switch (_controller.state) {
      RecordingState.idle => 'Siap merekam di Padang',
      RecordingState.recording => 'Ikuti rute GPS-mu',
      RecordingState.paused => 'Perekaman dijeda',
      RecordingState.autoPaused => 'Berhenti sementara',
    };
  }

  String get _guidanceSubtitle {
    final pos = _controller.currentPosition;
    final accuracy = _controller.gpsAccuracyMeters;
    final posText = pos == null
        ? 'Menunggu sinyal GPS'
        : 'Posisi: ${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';
    final accuracyText =
        accuracy == null ? '' : ' · ±${accuracy.toStringAsFixed(0)} m';
    final heading = _controller.headingDegrees;
    final headingText = heading == null || heading < 0
        ? ''
        : ' · arah ${_compassLabel(heading)}';
    return '$posText$accuracyText$headingText · ${_controller.mode.label}';
  }

  String _compassLabel(double degrees) {
    const labels = [
      'utara',
      'timur laut',
      'timur',
      'tenggara',
      'selatan',
      'barat daya',
      'barat',
      'barat laut',
    ];
    final index = ((degrees % 360) / 45).round() % labels.length;
    return labels[index];
  }

  Future<void> _confirmFinish() async {
    final c = _controller;
    final energy = c.mode.isVehicle
        ? 'Estimasi BBM ±${formatDecimal(c.fuelLiters, digits: 2)} liter'
        : 'Kalori ±${formatNumber(c.calories)} kkal';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Selesaikan aktivitas?'),
        content: Text(
          'Jarak ${formatDistance(c.distanceMeters)} dalam '
          '${formatDuration(c.elapsedSeconds)} akan disimpan ke Riwayat.\n'
          'Waktu berhenti ${formatDuration(c.stoppedSeconds)}.\n$energy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Lanjut rekam'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Selesai & simpan'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final activity = _controller.finish();
    final id = await DatabaseHelper.instance.insertActivity(activity);
    if (widget.settings.userId > 0) {
      unawaited(
        const AuthService().saveActivity(
          baseUrl: widget.settings.apiBaseUrl,
          userId: widget.settings.userId,
          activity: activity,
        ),
      );
    }
    widget.onSaved?.call();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Aktivitas tersimpan di Riwayat.')),
    );
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ActivityDetailScreen(
          activity: activity.copyWith(id: id),
          settings: widget.settings,
        ),
      ),
    );
  }

  Future<void> _confirmDiscard() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buang rekaman ini?'),
        content: const Text('Data rute yang belum disimpan akan hilang.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Buang'),
          ),
        ],
      ),
    );
    if (ok == true) _controller.discard();
  }

  void _recenter() {
    setState(() => _followPosition = true);
    try {
      _mapController.move(_currentLatLng, 16);
    } catch (_) {}
  }

  void _toggleSheet() {
    if (!_sheetController.isAttached) return;
    final target = _sheetExtent < 0.30 ? 0.54 : 0.14;
    _sheetController.animateTo(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            KayuhLogo(size: 36),
            SizedBox(width: 10),
            Text('Rekam Rute'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Live tracking keselamatan',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LiveTrackingScreen(
                    settings: widget.settings,
                    onSettingsChanged: widget.onSettingsChanged,
                    controller: _controller,
                  ),
                ),
              );
            },
            icon: Icon(
              widget.settings.liveActive
                  ? Icons.shield
                  : Icons.shield_outlined,
              color: widget.settings.liveActive ? AppColors.forest : null,
            ),
          ),
        ],
      ),
      body: KayuhBackground(
        seed: 1,
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final c = _controller;
            final route = _routePoints;
            return LayoutBuilder(
              builder: (context, constraints) {
                final totalHeight = constraints.maxHeight;
                final sheetPixels = _isFullScreen
                    ? 0.0
                    : (totalHeight * _sheetExtent).clamp(0.0, totalHeight);
                final bottomMapInset = _isFullScreen
                    ? 0.0
                    : (sheetPixels - 12).clamp(0.0, totalHeight);
                final chipBottom = _isFullScreen
                    ? 16.0
                    : (bottomMapInset + 12).clamp(12.0, totalHeight - 140);

                return Stack(
                  children: [
                    Positioned.fill(
                      child: Padding(
                        padding: _isFullScreen
                            ? EdgeInsets.zero
                            : const EdgeInsets.fromLTRB(12, 4, 12, 12),
                        child: ClipRRect(
                          borderRadius: _isFullScreen
                              ? BorderRadius.zero
                              : BorderRadius.circular(12),
                          child: Stack(
                            children: [
                              FlutterMap(
                                mapController: _mapController,
                                options: MapOptions(
                                  initialCenter: _currentLatLng,
                                  initialZoom: 16,
                                  onMapReady: () {
                                    if (_controller.currentPosition != null) {
                                      _followMap();
                                    }
                                  },
                                  onPositionChanged: (camera, hasGesture) {
                                    if (hasGesture && _followPosition) {
                                      setState(() => _followPosition = false);
                                    }
                                  },
                                ),
                                children: [
                                  if (_satelliteMode) ...[
                                    TileLayer(
                                      urlTemplate:
                                          'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                                      userAgentPackageName: 'com.kayuh.kayuh',
                                    ),
                                    TileLayer(
                                      urlTemplate:
                                          'https://services.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}',
                                      userAgentPackageName: 'com.kayuh.kayuh',
                                    ),
                                  ] else
                                    TileLayer(
                                      urlTemplate:
                                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                      userAgentPackageName: 'com.kayuh.kayuh',
                                    ),
                                  CircleLayer(
                                    circles: [
                                      CircleMarker(
                                        point: _currentLatLng,
                                        radius: 16 + (_pulsePhase * 28),
                                        useRadiusInMeter: true,
                                        color: AppColors.signOrange.withValues(
                                          alpha: (1 - _pulsePhase) * 0.28,
                                        ),
                                        borderColor:
                                            AppColors.signOrange.withValues(
                                          alpha: (1 - _pulsePhase) * 0.65,
                                        ),
                                        borderStrokeWidth: 2,
                                      ),
                                    ],
                                  ),
                                  if (route.length > 1)
                                    PolylineLayer(
                                      polylines: [
                                        Polyline(
                                          points: route,
                                          strokeWidth: 6,
                                          color: AppColors.leaf,
                                        ),
                                      ],
                                    ),
                                  MarkerLayer(
                                    markers: [
                                      if (route.isNotEmpty)
                                        Marker(
                                          point: route.first,
                                          width: 30,
                                          height: 30,
                                          child: const Icon(
                                            Icons.play_circle_fill,
                                            color: AppColors.forest,
                                            size: 28,
                                          ),
                                        ),
                                      Marker(
                                        point: _currentLatLng,
                                        width: 44,
                                        height: 44,
                                        child: Transform.scale(
                                          scale: 1.0 +
                                              (0.08 *
                                                  (0.5 - (_pulsePhase - 0.5).abs()) *
                                                  2),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: AppColors.signOrange,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white,
                                                width: 3,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.25),
                                                  blurRadius: 8,
                                                ),
                                              ],
                                            ),
                                            child: Icon(
                                              _iconForMode(c.mode),
                                              color: Colors.white,
                                              size: 22,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  RichAttributionWidget(
                                    attributions: [
                                      TextSourceAttribution(
                                        _satelliteMode
                                            ? 'Esri World Imagery'
                                            : '© OpenStreetMap contributors',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Positioned(
                                top: 12,
                                left: 12,
                                right: 72,
                                child: KayuhCard(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surface
                                      .withValues(alpha: 0.94),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        c.isAutoPaused
                                            ? Icons.traffic_outlined
                                            : Icons.navigation_outlined,
                                        color: AppColors.signOrange,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _guidanceTitle,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 16,
                                              ),
                                            ),
                                            Text(
                                              _guidanceSubtitle,
                                              style: TextStyle(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 12,
                                right: 12,
                                child: Container(
                                  width: 46,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .outline,
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            Colors.black.withValues(alpha: 0.14),
                                        blurRadius: 4,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Pusatkan posisi',
                                        onPressed: _recenter,
                                        icon: Icon(
                                          _followPosition
                                              ? Icons.my_location
                                              : Icons.location_searching,
                                          size: 20,
                                          color: _followPosition
                                              ? AppColors.signOrange
                                              : null,
                                        ),
                                      ),
                                      const Divider(height: 1, indent: 8, endIndent: 8),
                                      IconButton(
                                        tooltip: _satelliteMode
                                            ? 'Peta jalan (OSM)'
                                            : 'Peta satelit',
                                        onPressed: () {
                                          setState(() =>
                                              _satelliteMode = !_satelliteMode);
                                        },
                                        icon: Icon(
                                          _satelliteMode
                                              ? Icons.map_outlined
                                              : Icons.satellite_alt_outlined,
                                          size: 20,
                                          color: _satelliteMode
                                              ? AppColors.signOrange
                                              : null,
                                        ),
                                      ),
                                      const Divider(height: 1, indent: 8, endIndent: 8),
                                      IconButton(
                                        tooltip: _isFullScreen
                                            ? 'Keluar layar penuh'
                                            : 'Peta layar penuh',
                                        onPressed: () {
                                          setState(() =>
                                              _isFullScreen = !_isFullScreen);
                                        },
                                        icon: Icon(
                                          _isFullScreen
                                              ? Icons.fullscreen_exit
                                              : Icons.fullscreen,
                                          size: 20,
                                          color: _isFullScreen
                                              ? AppColors.signOrange
                                              : null,
                                        ),
                                      ),
                                      const Divider(height: 1, indent: 8, endIndent: 8),
                                      IconButton(
                                        tooltip: 'Live tracking',
                                        onPressed: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  LiveTrackingScreen(
                                                settings: widget.settings,
                                                onSettingsChanged:
                                                    widget.onSettingsChanged,
                                                controller: _controller,
                                              ),
                                            ),
                                          );
                                        },
                                        icon: Icon(
                                          widget.settings.liveActive
                                              ? Icons.shield
                                              : Icons.shield_outlined,
                                          size: 20,
                                          color: widget.settings.liveActive
                                              ? AppColors.forest
                                              : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 12,
                                bottom: chipBottom,
                                child: Chip(
                                  avatar: Icon(
                                    switch (c.state) {
                                      RecordingState.recording =>
                                        Icons.fiber_manual_record,
                                      RecordingState.autoPaused =>
                                        Icons.pause_circle_outline,
                                      RecordingState.paused =>
                                        Icons.pause_circle_outline,
                                      RecordingState.idle => Icons.gps_fixed,
                                    },
                                    size: 16,
                                    color: c.state == RecordingState.recording
                                        ? AppColors.signOrange
                                        : AppColors.forest,
                                  ),
                                  label: Text(
                                    switch (c.state) {
                                      RecordingState.idle => 'Siap · GPS',
                                      RecordingState.recording => 'Merekam',
                                      RecordingState.paused => 'Jeda manual',
                                      RecordingState.autoPaused =>
                                        'Jeda otomatis',
                                    },
                                  ),
                                ),
                              ),
                              if (c.isAutoPaused)
                                Positioned(
                                  left: 12,
                                  right: 12,
                                  bottom: chipBottom + 46,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.asphalt,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(
                                          Icons.traffic,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            'Jeda otomatis — berhenti. Waktu dan kilometer berhenti; jalan lagi untuk lanjut.',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                              height: 1.35,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (!_isFullScreen)
                      NotificationListener<DraggableScrollableNotification>(
                      onNotification: (notification) {
                        if ((notification.extent - _sheetExtent).abs() >
                            0.005) {
                          setState(() => _sheetExtent = notification.extent);
                        }
                        return false;
                      },
                      child: DraggableScrollableSheet(
                        controller: _sheetController,
                        initialChildSize: 0.54,
                        minChildSize: 0.14,
                        maxChildSize: 0.85,
                        snap: true,
                        snapSizes: const [0.14, 0.54, 0.85],
                        builder: (context, scrollController) {
                          return Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(16),
                              ),
                              border: Border(
                                top: BorderSide(
                                  color: Theme.of(context).colorScheme.outline,
                                  width: 1.6,
                                ),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.14),
                                  blurRadius: 6,
                                  offset: const Offset(0, -3),
                                ),
                              ],
                            ),
                            child: CustomScrollView(
                              controller: scrollController,
                              slivers: [
                                SliverToBoxAdapter(
                                  child: GestureDetector(
                                    onTap: _toggleSheet,
                                    behavior: HitTestBehavior.opaque,
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        10,
                                        16,
                                        8,
                                      ),
                                      child: Column(
                                        children: [
                                          Container(
                                            width: 44,
                                            height: 5,
                                            decoration: BoxDecoration(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant
                                                  .withValues(alpha: 0.35),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                _sheetExtent < 0.30
                                                    ? Icons.keyboard_arrow_up
                                                    : Icons.keyboard_arrow_down,
                                                size: 16,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                _sheetExtent < 0.30
                                                    ? 'Tarik ke atas untuk menu & statistik'
                                                    : 'Tarik ke bawah untuk perbesar peta',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                SliverPadding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 4, 16, 24),
                                  sliver: SliverList.list(
                                    children: [
                        if (c.errorMessage != null) ...[
                          MaterialBanner(
                            content: Text(c.errorMessage!),
                            actions: [
                              TextButton(
                                onPressed: () {
                                  setState(() => c.errorMessage = null);
                                },
                                child: const Text('Tutup'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                        ModePicker(
                          selected: c.mode,
                          compact: true,
                          onChanged: c.isActive
                              ? null
                              : (mode) {
                                  c.setMode(mode);
                                  widget.onModeChanged(mode);
                                  _controller.loadCurrentPosition();
                                  _recenter();
                                },
                        ),
                        const SizedBox(height: 14),
                        GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1.28,
                          children: [
                            StatTile(
                              label: 'Jarak',
                              value: formatDistance(c.distanceMeters),
                              icon: Icons.route,
                              valueColor: AppColors.signOrange,
                            ),
                            StatTile(
                              label: 'Waktu',
                              value: formatDuration(c.elapsedSeconds),
                              icon: Icons.timer_outlined,
                            ),
                            StatTile(
                              label: 'Kecepatan',
                              value: formatSpeed(c.currentSpeedKmh),
                              icon: Icons.speed,
                            ),
                            StatTile(
                              label: 'Rata-rata',
                              value: formatSpeed(c.avgSpeedKmh),
                              icon: Icons.show_chart,
                            ),
                            StatTile(
                              label: 'Elevasi',
                              value:
                                  '${c.elevationGainMeters.toStringAsFixed(0)} m',
                              icon: Icons.terrain_outlined,
                            ),
                            StatTile(
                              label: c.mode.isVehicle ? 'Estimasi BBM' : 'Kalori',
                              value: c.mode.isVehicle
                                  ? '${formatDecimal(c.fuelLiters, digits: 2)} L'
                                  : '${formatNumber(c.calories)} kkal',
                              icon: c.mode.isVehicle
                                  ? Icons.local_gas_station_outlined
                                  : Icons.local_fire_department_outlined,
                            ),
                          ],
                        ),
                        if (c.stoppedSeconds > 0) ...[
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Chip(
                              avatar: const Icon(Icons.pause_circle_outline),
                              label: Text(
                                'Total berhenti ${formatDuration(c.stoppedSeconds)}',
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        KayuhCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Column(
                            children: [
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                secondary: const Icon(Icons.traffic_outlined),
                                title: const Text('Auto-pause'),
                                subtitle: const Text(
                                  'Berhenti di lampu merah, waktu & jarak ikut berhenti.',
                                ),
                                value: widget.settings.autoPauseEnabled,
                                onChanged: (value) {
                                  widget.onSettingsChanged(
                                    widget.settings.copyWith(
                                      autoPauseEnabled: value,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        if (c.laps.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              c.mode.isVehicle ? 'Titik tanda' : 'Lap',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ...c.laps.map(
                            (lap) => KayuhCard(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: EdgeInsets.zero,
                              child: ListTile(
                                dense: true,
                                leading: CircleAvatar(
                                  radius: 15,
                                  backgroundColor:
                                      AppColors.signOrange.withValues(alpha: 0.14),
                                  child: Text(
                                    '${lap.number}',
                                    style: const TextStyle(
                                      color: AppColors.signOrange,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                title: Text(formatDistance(lap.distanceMeters)),
                                trailing: Text(formatDuration(lap.durationSeconds)),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        if (!c.isActive)
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: c.start,
                              icon: const Icon(Icons.play_arrow),
                              label: Text(c.mode.startLabel),
                            ),
                          )
                        else ...[
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _confirmDiscard,
                                  icon: const Icon(Icons.delete_outline),
                                  label: const Text('Buang'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: c.addLap,
                                  icon: const Icon(Icons.flag_outlined),
                                  label: Text(
                                    c.mode.isVehicle ? 'Tandai' : 'Lap',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: FilledButton.icon(
                                  onPressed: c.state ==
                                          RecordingState.recording
                                      ? c.pause
                                      : c.resume,
                                  icon: Icon(
                                    c.state == RecordingState.recording
                                        ? Icons.pause
                                        : Icons.play_arrow,
                                  ),
                                  label: Text(
                                    c.state == RecordingState.recording
                                        ? 'Jeda'
                                        : 'Lanjut',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _confirmFinish,
                              icon: const Icon(Icons.stop),
                              label: const Text('Selesaikan Aktivitas'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ],
  );
},
);
          },
        ),
      ),
    );
  }
}
