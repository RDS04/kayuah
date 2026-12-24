import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';

import '../models/activity_mode.dart';
import '../services/auth_service.dart';
import '../services/compass_service.dart';
import '../services/database_helper.dart';
import '../services/recording_controller.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/countdown_dialog.dart';
import '../widgets/kayuh_widgets.dart';
import '../widgets/stat_tile.dart';
import 'activity_detail_screen.dart';
import 'live_tracking_screen.dart';

part 'record_map_view.dart';
part 'record_controls_sheet.dart';
part 'record_map_widgets.dart';
part 'record_fullscreen_controls.dart';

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
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final RecordingController _controller = RecordingController();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  final MapController _mapController = MapController();

  bool _followPosition = true;
  bool _compassFollow = true;
  bool _is3dMap = false;
  bool _isFullScreen = false;
  bool _satelliteMode = false;
  double _sheetExtent = 0.32;
  double _mapRotation = 0.0;
  double _smoothRotation = 0.0;
  double? _compassHeading;
  double _pulsePhase = 0.0;
  Ticker? _ticker;
  Duration _lastTick = Duration.zero;
  StreamSubscription<double>? _compassSub;

  static const LatLng _padang = LatLng(-0.9492, 100.3543);

  double get _activeHeading {
    final gpsHeading = _controller.headingDegrees;
    if (_controller.currentSpeedKmh >= 2.5 &&
        gpsHeading != null &&
        gpsHeading >= 0) {
      return gpsHeading;
    }
    if (_compassHeading != null) return _compassHeading!;
    if (gpsHeading != null && gpsHeading >= 0) return gpsHeading;
    return 0.0;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.mode = widget.mode;
    _controller.onStopFromNotification = _finishImmediately;
    _configureController();
    _controller.addListener(_followMap);
    _restoreOrLoadPosition();
    _compassSub = CompassService.headingStream.listen((heading) {
      _compassHeading = heading;
    });
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    if (!mounted) return;
    final dt = _lastTick == Duration.zero
        ? 0.016
        : ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    var needsRebuild = false;
    final nextPulse = (_pulsePhase + dt * 0.9) % 1.0;
    if ((nextPulse - _pulsePhase).abs() > 0.015) {
      _pulsePhase = nextPulse;
      needsRebuild = true;
    }

    if (_compassFollow) {
      final targetRot = -_activeHeading;
      final diff = ((targetRot - _smoothRotation + 540.0) % 360.0) - 180.0;
      if (diff.abs() > 0.08) {
        final factor = 1.0 - math.exp(-12.0 * dt);
        _smoothRotation += diff * factor;
        _mapRotation = _smoothRotation;
        needsRebuild = true;
        try {
          if (_followPosition) {
            final zoom = _mapController.camera.zoom;
            _mapController.moveAndRotate(
              _centeredTarget(_currentLatLng, zoom),
              zoom,
              _smoothRotation,
            );
          } else {
            _mapController.rotate(_smoothRotation);
          }
        } catch (_) {}
      }
    }

    if (needsRebuild) {
      setState(() {});
    }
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

  LatLng _centeredTarget(LatLng pos, double zoom) {
    if (_isFullScreen || !mounted) return pos;
    final h = MediaQuery.sizeOf(context).height;
    final shiftPx = h * _sheetExtent * 0.24;
    if (shiftPx <= 1) return pos;
    final latRad = pos.latitude * math.pi / 180;
    final metersPerPx =
        156543.03392 * math.cos(latRad) / math.pow(2.0, zoom);
    final distMeters = shiftPx * metersPerPx;
    final rotRad = (-_mapRotation) * math.pi / 180;
    final dLat = -distMeters * math.cos(rotRad) / 111320.0;
    final cosLat = math.cos(latRad).abs().clamp(0.1, 1.0);
    final dLng = -distMeters * math.sin(rotRad) / (111320.0 * cosLat);
    return LatLng(pos.latitude + dLat, pos.longitude + dLng);
  }

  void _followMap() {
    if (!_followPosition) return;
    final position = _controller.currentPosition;
    if (position == null) return;
    try {
      final zoom = _mapController.camera.zoom;
      final target = _centeredTarget(
        LatLng(position.latitude, position.longitude),
        zoom,
      );
      if (_compassFollow) {
        _mapController.moveAndRotate(target, zoom, _smoothRotation);
      } else {
        _mapController.move(target, zoom);
      }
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
    _compassSub?.cancel();
    _ticker?.dispose();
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
    final heading = _activeHeading;
    final headingText = ' · arah ${_compassLabel(heading)}';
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
        ? 'Estimasi BBM Â±${formatDecimal(c.fuelLiters, digits: 2)} liter'
        : 'Kalori Â±${formatNumber(c.calories)} kkal';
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
    await _finishImmediately();
  }

  Future<void> _finishImmediately() async {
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

  Future<void> _startWithCountdown() async {
    final ready = await _controller.ensureReadyToRecord();
    if (!ready || !mounted) return;
    final go = await showRecordingCountdown(
      context,
      mode: _controller.mode,
    );
    if (!go || !mounted) return;
    await _controller.start();
  }

  void _updateState(VoidCallback fn) => setState(fn);

  void _centerOnMe() {
    setState(() {
      _followPosition = true;
    });
    try {
      _mapController.moveAndRotate(
        _centeredTarget(_currentLatLng, 17.0),
        17.0,
        _compassFollow ? _smoothRotation : 0,
      );
    } catch (_) {}
  }

  void _recenter() {
    setState(() {
      _followPosition = true;
      _compassFollow = true;
      _smoothRotation = -_activeHeading;
      _mapRotation = _smoothRotation;
    });
    try {
      _mapController.moveAndRotate(
        _centeredTarget(_currentLatLng, 17.0),
        17.0,
        _smoothRotation,
      );
    } catch (_) {}
  }

  void _toggleSheet() {
    if (!_sheetController.isAttached) return;
    final target = _sheetExtent < 0.40 ? 0.58 : 0.24;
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
                    ? 132.0
                    : (bottomMapInset + 12).clamp(12.0, totalHeight - 140);

                return Stack(
                  children: [
                    _buildMapLayer(c, route, chipBottom),
                    if (_isFullScreen)
                      _buildFullscreenBottomBar(c)
                    else
                      _buildControlsSheet(c),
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
