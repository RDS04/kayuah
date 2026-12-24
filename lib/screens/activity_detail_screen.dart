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
import '../widgets/stat_tile.dart';
import 'share_studio_screen.dart';

part 'activity_detail_map.dart';
part 'activity_detail_sections.dart';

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

  void _updateState(VoidCallback fn) => setState(fn);

  @override
  void initState() {
    super.initState();
    _activity = widget.activity;
    _replayController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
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
    try {
      _mapController.moveAndRotate(
        pt,
        _is3dMode ? 16.0 : 15.0,
        _is3dMode ? -_replayHeadingDeg : 0,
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
    final a = points[index];
    final b = points[index + 1];
    final dLng = b.lng - a.lng;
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

  double get _replayElevation {
    final points = _activity.points;
    if (points.isEmpty) return 0;
    if (points.length == 1) return points.first.elevation;
    final position = _replayController.value * (points.length - 1);
    final index = position.floor().clamp(0, points.length - 2);
    final fraction = position - index;
    final a = points[index];
    final b = points[index + 1];
    return a.elevation + (b.elevation - a.elevation) * fraction;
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

  void _toggleReplay() {
    if (_replaying) {
      _replayController.stop();
      setState(() => _replaying = false);
      return;
    }
    if (_replayController.value >= 1) {
      _replayController.value = 0;
    }
    setState(() => _replaying = true);
    _replayController.forward();
  }

  void _resetReplay() {
    _replayController.stop();
    _replayController.value = 0;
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
      appBar: AppBar(
        title: Text(
          _activity.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Bagikan',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ShareStudioScreen(
                    activity: _activity,
                    settings: widget.settings,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: KayuhBackground(
        seed: 1,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            _buildMapCard(center, route),
            _buildDetailsSection(splits, energyLabel, energyValue),
          ],
        ),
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

class _ElevationPainter extends CustomPainter {
  final List<double> elevations;
  final Color color;

  const _ElevationPainter(this.elevations, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (elevations.length < 2) return;
    final minE = elevations.reduce(math.min);
    final maxE = elevations.reduce(math.max);
    final range = (maxE - minE).abs() < 1 ? 1.0 : maxE - minE;

    Offset pointAt(int i) {
      final x = size.width * i / (elevations.length - 1);
      final y = size.height -
          ((elevations[i] - minE) / range) * (size.height - 18) -
          9;
      return Offset(x, y);
    }

    final fill = Path()..moveTo(0, size.height);
    for (var i = 0; i < elevations.length; i++) {
      final point = pointAt(i);
      fill.lineTo(point.dx, point.dy);
    }
    fill
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = color.withValues(alpha: 0.18));

    final line = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
    for (var i = 1; i < elevations.length; i++) {
      final point = pointAt(i);
      line.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ElevationPainter oldDelegate) =>
      oldDelegate.elevations != elevations || oldDelegate.color != color;
}
