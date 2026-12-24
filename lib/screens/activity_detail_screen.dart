import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../models/activity.dart';
import '../models/activity_mode.dart';
import '../services/database_helper.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_widgets.dart';
import 'share_studio_screen.dart';

part 'activity_detail_map.dart';
part 'activity_detail_sections.dart';
part 'activity_detail_insights.dart';
part 'activity_detail_flyover.dart';
part 'activity_detail_charts.dart';

class ActivityDetailScreen extends StatefulWidget {
  final ActivityModel activity;
  final AppSettings settings;

  const ActivityDetailScreen({
    super.key,
    required this.activity,
    required this.settings,
  });

  @override
  State<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends State<ActivityDetailScreen>
    with SingleTickerProviderStateMixin {
  late ActivityModel _activity;
  late final AnimationController _replayController;
  final MapController _mapController = MapController();
  bool _replaying = false;
  bool _is3dMode = true;
  bool _liked = false;
  int? _effortRating;
  final List<String> _companions = [];
  double _smoothHeadingDeg = 0;
  Duration _lastReplayElapsed = Duration.zero;

  void _updateState(VoidCallback fn) => setState(fn);

  @override
  void initState() {
    super.initState();
    _activity = widget.activity;
    final km = _activity.distanceMeters / 1000;
    final durationSec = (18 + km * 1.3).clamp(20, 42).round();
    _replayController = AnimationController(
      vsync: this,
      duration: Duration(seconds: durationSec),
    )
      ..addListener(_onReplayTick)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() => _replaying = false);
        }
      });
  }

  void _onReplayTick() {
    if (!mounted) return;
    setState(() {});
    if (!_replaying) return;
    final pt = _replayPoint;
    if (pt == null) return;
    final elapsed = _replayController.lastElapsedDuration ?? Duration.zero;
    final dt = _lastReplayElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastReplayElapsed).inMicroseconds / 1e6)
            .clamp(0.001, 0.05);
    _lastReplayElapsed = elapsed;

    final targetHeading = _replayHeadingDeg;
    final diff = ((targetHeading - _smoothHeadingDeg + 540.0) % 360.0) - 180.0;
    _smoothHeadingDeg += diff * (1.0 - math.exp(-3.8 * dt));

    try {
      _mapController.moveAndRotate(
        pt,
        _is3dMode ? 16.2 : 15.2,
        _is3dMode ? -_smoothHeadingDeg : 0,
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _replayController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  List<LatLng> get _route =>
      _activity.points.map((p) => LatLng(p.lat, p.lng)).toList();

  LatLng? get _replayPoint {
    final points = _activity.points;
    if (points.isEmpty) return null;
    if (points.length == 1) {
      return LatLng(points.first.lat, points.first.lng);
    }
    final position = _replayController.value * (points.length - 1);
    final index = position.floor().clamp(0, points.length - 2);
    final fraction = position - index;
    final a = points[index];
    final b = points[index + 1];
    return LatLng(
      a.lat + (b.lat - a.lat) * fraction,
      a.lng + (b.lng - a.lng) * fraction,
    );
  }

  double get _replayHeadingDeg {
    final points = _activity.points;
    if (points.length < 2) return 0;
    final position = _replayController.value * (points.length - 1);
    final index = position.floor().clamp(0, points.length - 2);
    final lookAhead = math.max(2, (points.length * 0.03).round());
    final nextIndex = (index + lookAhead).clamp(index + 1, points.length - 1);
    final a = points[index];
    final b = points[nextIndex];
    final midLatRad = ((a.lat + b.lat) / 2) * math.pi / 180;
    final dLng = (b.lng - a.lng) * math.cos(midLatRad);
    final dLat = b.lat - a.lat;
    if (dLng == 0 && dLat == 0) return 0;
    return math.atan2(dLng, dLat) * 180 / math.pi;
  }

  List<LatLng> get _traveledRoute {
    final points = _activity.points;
    if (points.isEmpty) return const [];
    final position = _replayController.value * (points.length - 1);
    final index = position.floor().clamp(0, points.length - 1);
    final traveled = points
        .take(index + 1)
        .map((p) => LatLng(p.lat, p.lng))
        .toList();
    final current = _replayPoint;
    if (current != null) traveled.add(current);
    return traveled;
  }

  List<(int, LatLng)> get _kmMarkers {
    final result = <(int, LatLng)>[];
    final points = _activity.points;
    if (points.length < 2) return result;
    var cumulative = 0.0;
    var nextKm = 1000.0;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      final segment = Geolocator.distanceBetween(a.lat, a.lng, b.lat, b.lng);
      while (segment > 0 && cumulative + segment >= nextKm) {
        final fraction = (nextKm - cumulative) / segment;
        result.add((
          (nextKm / 1000).round(),
          LatLng(
            a.lat + (b.lat - a.lat) * fraction,
            a.lng + (b.lng - a.lng) * fraction,
          ),
        ));
        nextKm += 1000;
      }
      cumulative += segment;
    }
    if (result.length <= 30) return result;
    return result.where((marker) => marker.$1 % 5 == 0).toList();
  }

  List<(int, int, double)> get _splits {
    final result = <(int, int, double)>[];
    final points = _activity.points;
    if (points.length < 2) return result;
    var cumulative = 0.0;
    var nextKm = 1000.0;
    var splitStart = points.first.timestamp;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      cumulative += Geolocator.distanceBetween(a.lat, a.lng, b.lat, b.lng);
      if (cumulative >= nextKm) {
        final seconds = b.timestamp.difference(splitStart).inSeconds;
        final speed = seconds == 0 ? 0.0 : 1000 / seconds * 3.6;
        result.add(((nextKm / 1000).round(), seconds, speed));
        splitStart = b.timestamp;
        nextKm += 1000;
      }
    }
    return result;
  }

  double get _maxElevationMeters {
    if (_activity.points.isEmpty) return _activity.elevationGainMeters;
    var maxEl = _activity.points.first.elevation;
    for (final pt in _activity.points) {
      if (pt.elevation > maxEl) maxEl = pt.elevation;
    }
    return maxEl;
  }

  List<double> get _speedSeries {
    final pts = _activity.points;
    if (pts.length < 2) return [_activity.avgSpeedKmh];
    final out = <double>[];
    final step = math.max(1, (pts.length / 60).floor());
    for (var i = step; i < pts.length; i += step) {
      final a = pts[i - step];
      final b = pts[i];
      final dist = Geolocator.distanceBetween(a.lat, a.lng, b.lat, b.lng);
      final sec = math.max(1, b.timestamp.difference(a.timestamp).inSeconds);
      out.add((dist / sec * 3.6).clamp(0.0, 75.0));
    }
    return out.length < 2 ? [_activity.avgSpeedKmh, _activity.avgSpeedKmh] : out;
  }

  void _toggleReplay() {
    if (_replaying) {
      _replayController.stop();
      setState(() => _replaying = false);
      return;
    }
    if (_replayController.value >= 1 || _replayController.value == 0) {
      _replayController.value = 0;
      _smoothHeadingDeg = _replayHeadingDeg;
    }
    _lastReplayElapsed = Duration.zero;
    setState(() => _replaying = true);
    _replayController.forward();
  }

  void _resetReplay() {
    _replayController.stop();
    _replayController.value = 0;
    _lastReplayElapsed = Duration.zero;
    _smoothHeadingDeg = 0;
    setState(() => _replaying = false);
    final route = _route;
    if (route.isNotEmpty) {
      try {
        _mapController.moveAndRotate(route[route.length ~/ 2], 14, 0);
      } catch (_) {}
    }
  }

  Future<void> _savePhotoPath(String? photoPath) async {
    final updated = photoPath == null
        ? _activity.copyWith(clearPhoto: true)
        : _activity.copyWith(photoPath: photoPath);
    setState(() => _activity = updated);
    await DatabaseHelper.instance.updateActivity(updated);
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
      );
      if (picked == null) return;
      await _savePhotoPath(picked.path);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto aktivitas diperbarui.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Foto belum bisa dipilih: $e')),
      );
    }
  }

  void _openFullScreenFlyover(List<LatLng> route) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _FullScreen3DFlyoverPage(
          activity: _activity,
          route: route,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final route = _route;
    final center = route.isEmpty
        ? const LatLng(-0.9492, 100.3543)
        : route[route.length ~/ 2];
    final splits = _splits;
    final energyLabel = _activity.isVehicle ? 'Estimasi BBM' : 'Kalori';
    final energyValue = _activity.isVehicle
        ? '${formatDecimal(_activity.fuelLiters, digits: 2)} L'
        : '${formatNumber(_activity.caloriesForWeight(widget.settings.currentWeightKg))} kkal';

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: _buildMapCard(center, route),
          ),
          DraggableScrollableSheet(
            initialChildSize: 0.44,
            minChildSize: 0.16,
            maxChildSize: 0.90,
            snap: true,
            snapSizes: const [0.16, 0.44, 0.90],
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(22),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.only(top: 10, bottom: 28),
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    _buildDetailsSection(splits, energyLabel, energyValue),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _photoWidget() {
    if (_activity.hasSamplePhoto) {
      return const Stack(
        fit: StackFit.expand,
        children: [
          SamplePhotoArtwork(),
          Positioned(
            left: 12,
            bottom: 12,
            child: Chip(
              visualDensity: VisualDensity.compact,
              label: Text('Foto contoh'),
            ),
          ),
        ],
      );
    }
    if (_activity.hasPhoto) {
      return Image.file(
        File(_activity.photoPath!),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SamplePhotoArtwork(),
      );
    }
    return Container(
      color: AppColors.forest.withValues(alpha: 0.10),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            KayuhLogo(size: 64),
            SizedBox(height: 10),
            Text(
              'Belum ada foto aktivitas',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            Text('Pilih foto dari HP atau pakai foto contoh.'),
          ],
        ),
      ),
    );
  }
}
