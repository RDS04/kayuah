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

  @override
  void initState() {
    super.initState();
    _activity = widget.activity;
    _replayController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )
      ..addListener(() => setState(() {}))
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() => _replaying = false);
        }
      });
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
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: SizedBox(
                  height: 320,
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: center,
                          initialZoom: 14,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.kayuh.kayuh',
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
                              for (final marker in _kmMarkers)
                                Marker(
                                  point: marker.$2,
                                  width: 28,
                                  height: 28,
                                  child: CircleAvatar(
                                    radius: 14,
                                    backgroundColor: Colors.white,
                                    child: Text(
                                      '${marker.$1}',
                                      style: const TextStyle(
                                        color: AppColors.asphalt,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                              if (route.isNotEmpty)
                                Marker(
                                  point: route.first,
                                  width: 34,
                                  height: 34,
                                  child: const Icon(
                                    Icons.play_circle_fill,
                                    color: AppColors.forest,
                                    size: 32,
                                  ),
                                ),
                              if (route.isNotEmpty)
                                Marker(
                                  point: route.last,
                                  width: 34,
                                  height: 34,
                                  child: const Icon(
                                    Icons.flag,
                                    color: AppColors.signOrange,
                                    size: 32,
                                  ),
                                ),
                              if (_replayPoint != null &&
                                  (_replaying || _replayController.value > 0))
                                Marker(
                                  point: _replayPoint!,
                                  width: 34,
                                  height: 34,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.asphalt,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 3,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.navigation,
                                      color: Colors.white,
                                      size: 17,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const RichAttributionWidget(
                            attributions: [
                              TextSourceAttribution(
                                '© OpenStreetMap contributors',
                              ),
                            ],
                          ),
                        ],
                      ),
                      Positioned(
                        left: 12,
                        bottom: 12,
                        child: Chip(
                          avatar: const Icon(Icons.route, size: 17),
                          label: Text(
                            '${_activity.mode.label} · ${_activity.sourceLabel}',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KayuhCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _activity.points.length < 2
                                    ? null
                                    : _toggleReplay,
                                icon: Icon(
                                  _replaying
                                      ? Icons.pause
                                      : Icons.play_arrow,
                                ),
                                label: Text(
                                  _replaying
                                      ? 'Jeda putar ulang'
                                      : 'Putar ulang rute',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton.icon(
                              onPressed: _resetReplay,
                              icon: const Icon(Icons.replay),
                              label: const Text('Ulang'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                          value: _replayController.value,
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(99),
                          backgroundColor:
                              Theme.of(context).colorScheme.outlineVariant,
                          valueColor: const AlwaysStoppedAnimation(
                            AppColors.signOrange,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${_activity.mode.label} · ${formatDateTime(_activity.startTime)} · ${_activity.sourceLabel}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.05,
                    children: [
                      StatTile(
                        label: 'Jarak',
                        value: formatDistance(_activity.distanceMeters),
                        icon: Icons.route,
                        valueColor: AppColors.signOrange,
                      ),
                      StatTile(
                        label: 'Durasi bergerak',
                        value: formatDuration(_activity.durationSeconds),
                        icon: Icons.timer_outlined,
                      ),
                      StatTile(
                        label: 'Kecepatan rata-rata',
                        value: formatSpeed(_activity.avgSpeedKmh),
                        icon: Icons.speed,
                      ),
                      StatTile(
                        label: 'Kecepatan maks',
                        value: formatSpeed(_activity.maxSpeedKmh),
                        icon: Icons.bolt_outlined,
                      ),
                      StatTile(
                        label: energyLabel,
                        value: energyValue,
                        icon: _activity.isVehicle
                            ? Icons.local_gas_station_outlined
                            : Icons.local_fire_department_outlined,
                      ),
                      StatTile(
                        label: 'Pace',
                        value: formatPace(_activity.paceSecondsPerKm),
                        icon: Icons.directions_run_outlined,
                      ),
                      StatTile(
                        label: 'Kenaikan elevasi',
                        value:
                            '${_activity.elevationGainMeters.toStringAsFixed(0)} m',
                        icon: Icons.terrain_outlined,
                      ),
                      StatTile(
                        label: 'Waktu berhenti',
                        value: formatDuration(_activity.stoppedSeconds),
                        icon: Icons.pause_circle_outline,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const SectionTitle(
                    title: 'Foto aktivitas',
                    subtitle:
                        'Foto ini ikut tampil di Detail dan template Bagikan.',
                  ),
                  const SizedBox(height: 10),
                  KayuhCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                          child: SizedBox(
                            height: 220,
                            width: double.infinity,
                            child: _photoWidget(),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: _pickPhoto,
                                icon: const Icon(Icons.photo_library_outlined),
                                label: const Text('Pilih foto dari HP'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _savePhotoPath('sample'),
                                icon: const Icon(Icons.image_outlined),
                                label: const Text('Foto contoh'),
                              ),
                              if (_activity.hasPhoto)
                                TextButton.icon(
                                  onPressed: () => _savePhotoPath(null),
                                  icon: const Icon(Icons.delete_outline),
                                  label: const Text('Hapus foto'),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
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
                      label: const Text('Bagikan aktivitas'),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const SectionTitle(title: 'Profil elevasi'),
                  const SizedBox(height: 10),
                  KayuhCard(
                    child: SizedBox(
                      height: 140,
                      width: double.infinity,
                      child: _activity.points.length < 2
                          ? const Center(
                              child: Text('Data elevasi tidak cukup.'),
                            )
                          : CustomPaint(
                              painter: _ElevationPainter(
                                _activity.points
                                    .map((p) => p.elevation)
                                    .toList(),
                                AppColors.signOrange,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const SectionTitle(title: 'Split per kilometer'),
                  const SizedBox(height: 8),
                  if (splits.isEmpty)
                    const KayuhCard(
                      child: Text('Belum ada split penuh 1 km.'),
                    ),
                  ...splits.map(
                    (split) => KayuhCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 16,
                          backgroundColor:
                              AppColors.signOrange.withValues(alpha: 0.14),
                          child: Text(
                            '${split.$1}',
                            style: const TextStyle(
                              color: AppColors.signOrange,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        title: Text('Km ${split.$1}'),
                        subtitle: Text(formatSpeed(split.$3)),
                        trailing: Text(
                          formatDuration(split.$2),
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
