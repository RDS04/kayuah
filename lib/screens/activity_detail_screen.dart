import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../models/activity.dart';
import '../models/activity_mode.dart';
import '../services/database_helper.dart';
import '../services/mapbox_config.dart';
import '../services/offline_tile_provider.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'share_studio_screen.dart';

part 'activity_detail_map.dart';
part 'activity_detail_sections.dart';
part 'activity_detail_charts.dart';
part 'activity_detail_flyover.dart';

/// Detail aktivitas Kayuh/KAYUAH — desain profesional dan elegan.
///
/// Panel data bersih bergaris rambut (hairline), angka tabular tegas,
/// radius sudut kecil, satu aksen oranye rambu pada jarak. Tanpa kartu
/// membulat besar, tanpa pola latar, tanpa ilustrasi kartun.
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
  bool _kudosGiven = false;

  void _updateState(VoidCallback fn) => setState(fn);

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
    final route = _route;
    if (route.length < 2) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _FullScreen3DFlyoverPage(
          activity: _activity,
          route: route,
        ),
      ),
    );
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

  void _openShareStudio() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ShareStudioScreen(
          activity: _activity,
          settings: widget.settings,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final route = _route;
    final center = route.isEmpty
        ? const LatLng(-0.9492, 100.3543)
        : route[route.length ~/ 2];
    final splits = _splits;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Aktivitas'),
        actions: [
          IconButton(
            tooltip: 'Bagikan',
            onPressed: _openShareStudio,
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _header(context),
          const SizedBox(height: 18),
          _mapPanel(context, route: route, center: center, dark: dark),
          const SizedBox(height: 14),
          _replayControls(context),
          const SizedBox(height: 28),
          _statsPanel(context),
          const SizedBox(height: 12),
          _specRows(context),
          const SizedBox(height: 32),
          _SectionHeader(
            title: 'Foto aktivitas',
            trailing: OutlinedButton(
              onPressed: _pickPhoto,
              style: _outlineStyle(context, accent: true),
              child: const Text('Tambah foto'),
            ),
          ),
          const SizedBox(height: 12),
          _photoPanel(context),
          const SizedBox(height: 10),
          _photoActions(context),
          const SizedBox(height: 28),
          _kudosShareRow(context),
          const SizedBox(height: 32),
          const _SectionHeader(title: 'Profil elevasi'),
          const SizedBox(height: 12),
          _elevationPanel(context),
          const SizedBox(height: 32),
          const _SectionHeader(title: 'Split per kilometer'),
          const SizedBox(height: 12),
          _splitsPanel(context, splits),
          const SizedBox(height: 20),
          Text(
            '${_activity.mode.label} · ${_activity.sourceLabel} · '
            'peta © OpenStreetMap contributors',
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppColors.signOrange,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${_activity.mode.label.toUpperCase()} · '
                '${formatDateTime(_activity.startTime).toUpperCase()}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          _activity.title,
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _activity.sourceLabel,
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Satu sel statistik pada panel data.
class _Stat {
  final String label;
  final String value;
  final String unit;
  final bool accent;

  const _Stat({
    required this.label,
    required this.value,
    this.unit = '',
    this.accent = false,
  });
}

/// Judul bagian: teks tegas + aksi opsional di kanan.
class _SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const _SectionHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}
