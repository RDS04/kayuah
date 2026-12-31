import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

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
    with TickerProviderStateMixin {
  late ActivityModel _activity;
  late final AnimationController _replayController;
  late final AnimationController _introController;
  late final AnimationController _outroController;
  final MapController _mapController = MapController();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  bool _replaying = false;
  bool _inIntro = false;
  bool _inOutro = false;
  bool _outroExitToNormal = false;
  bool _inline3d = false;
  bool _inlineSatellite = false;
  bool _kudosGiven = false;
  double _sheetExtent = 0.56;
  double _smoothHeading = 0;
  bool _mapReady = false;
  late final int _baseReplayDurationMs;
  int _speedMultiplier = 1;
  double _inlineZoom = 16.0;
  LatLng _introFromCenter = const LatLng(-0.9492, 100.3543);
  double _introFromZoom = 14;
  double _introFromRotation = 0;
  LatLng _outroFromCenter = const LatLng(-0.9492, 100.3543);
  double _outroFromZoom = 16;
  double _outroFromRotation = 0;
  LatLng _outroToCenter = const LatLng(-0.9492, 100.3543);
  double _outroToZoom = 13.5;

  void _updateState(VoidCallback fn) => setState(fn);

  @override
  void initState() {
    super.initState();
    _activity = widget.activity;
    final km = _activity.distanceMeters / 1000;
    _baseReplayDurationMs = (36 + km * 5.0).clamp(36, 140).round() * 1000;
    _replayController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _baseReplayDurationMs),
    )
      ..addListener(_onInlineReplayTick)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _replaying = false);
          _startOutro(exitToNormal: true);
        }
      });
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )
      ..addListener(_onIntroTick)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted && _inIntro) {
          setState(() => _inIntro = false);
          _replayController.forward();
        }
      });
    _outroController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )
      ..addListener(_onOutroTick)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted && _inOutro) {
          final exit = _outroExitToNormal;
          setState(() {
            _inOutro = false;
            _outroExitToNormal = false;
            if (exit) {
              _replayController.value = 0;
              _inline3d = false;
              _inlineZoom = 15.2;
              _speedMultiplier = 1;
            } else {
              _inlineZoom = _outroToZoom;
            }
          });
          if (exit) {
            _replayController.duration =
                Duration(milliseconds: _baseReplayDurationMs);
          }
        }
      });
  }

  @override
  void dispose() {
    _outroController.dispose();
    _introController.dispose();
    _replayController.dispose();
    _mapController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  List<LatLng> get _route =>
      _activity.points.map((p) => LatLng(p.lat, p.lng)).toList();

  void _onIntroTick() {
    if (!mounted || !_inIntro || !_mapReady || _route.isEmpty) return;
    final t = Curves.easeInOutCubic.transform(_introController.value);
    final to = _route.first;
    final lat = _introFromCenter.latitude +
        (to.latitude - _introFromCenter.latitude) * t;
    final lng = _introFromCenter.longitude +
        (to.longitude - _introFromCenter.longitude) * t;
    final zoom = _introFromZoom + (_inlineZoom - _introFromZoom) * t;
    final targetRot = -_smoothHeading;
    final rotDiff = ((targetRot - _introFromRotation + 540.0) % 360.0) - 180.0;
    final rot = _introFromRotation + rotDiff * t;
    try {
      _mapController.moveAndRotate(LatLng(lat, lng), zoom, rot);
    } catch (_) {}
    setState(() {});
  }

  void _onOutroTick() {
    if (!mounted || !_inOutro || !_mapReady || _route.isEmpty) return;
    final t = Curves.easeInOutCubic.transform(_outroController.value);
    final lat = _outroFromCenter.latitude +
        (_outroToCenter.latitude - _outroFromCenter.latitude) * t;
    final lng = _outroFromCenter.longitude +
        (_outroToCenter.longitude - _outroFromCenter.longitude) * t;
    final zoom = _outroFromZoom + (_outroToZoom - _outroFromZoom) * t;
    final rotDiff = ((0.0 - _outroFromRotation + 540.0) % 360.0) - 180.0;
    final rot = _outroFromRotation + rotDiff * t;
    try {
      _mapController.moveAndRotate(LatLng(lat, lng), zoom, rot);
    } catch (_) {}
  }

  void _startOutro({required bool exitToNormal}) {
    if (!_mapReady || _route.length < 2) {
      if (exitToNormal) {
        setState(() {
          _inOutro = false;
          _outroExitToNormal = false;
          _replaying = false;
          _inIntro = false;
          _replayController.value = 0;
          _inline3d = false;
          _inlineZoom = 15.2;
          _speedMultiplier = 1;
        });
        _replayController.duration =
            Duration(milliseconds: _baseReplayDurationMs);
      }
      return;
    }
    try {
      final cam = _mapController.camera;
      final screenSize = MediaQuery.sizeOf(context);
      final targetPad = exitToNormal
          ? EdgeInsets.fromLTRB(
              36,
              92,
              36,
              (screenSize.height * _sheetExtent) + 28,
            )
          : const EdgeInsets.fromLTRB(44, 110, 44, 196);
      final fitted = CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(_route),
        padding: targetPad,
      ).fit(cam);
      _outroFromCenter = cam.center;
      _outroFromZoom = cam.zoom;
      _outroFromRotation = cam.rotation;
      _outroToCenter = fitted.center;
      _outroToZoom = fitted.zoom;
      setState(() {
        _inIntro = false;
        _replaying = false;
        _inOutro = true;
        _outroExitToNormal = exitToNormal;
        if (exitToNormal) {
          _inline3d = false;
        }
      });
      _outroController.forward(from: 0);
    } catch (_) {
      if (exitToNormal) {
        setState(() {
          _inOutro = false;
          _outroExitToNormal = false;
          _replayController.value = 0;
          _inline3d = false;
          _speedMultiplier = 1;
        });
        _fitRouteToVisibleArea(_sheetExtent, MediaQuery.sizeOf(context));
      }
    }
  }

  void _onInlineReplayTick() {
    if (!mounted) return;
    setState(() {});
    if (!_replaying || _inIntro || !_mapReady) return;
    final pt = _replayPoint;
    if (pt == null) return;
    final target = _targetHeading;
    final diff = ((target - _smoothHeading + 540.0) % 360.0) - 180.0;
    _smoothHeading += diff * 0.06;
    try {
      _mapController.moveAndRotate(
        pt,
        _inlineZoom,
        -_smoothHeading,
      );
    } catch (_) {}
  }

  void _cycleReplaySpeed() {
    const speeds = [1, 2, 4, 8];
    final next = speeds[(speeds.indexOf(_speedMultiplier) + 1) % speeds.length];
    setState(() => _speedMultiplier = next);
    _replayController.duration =
        Duration(milliseconds: (_baseReplayDurationMs / next).round());
    if (_replaying && !_inIntro && _replayController.value < 1.0) {
      _replayController.forward(from: _replayController.value);
    }
  }

  void _zoomMapBy(double delta) {
    final next = (_inlineZoom + delta).clamp(4.0, 19.0);
    setState(() => _inlineZoom = next);
    if (!_mapReady) return;
    try {
      final cam = _mapController.camera;
      _mapController.moveAndRotate(cam.center, next, cam.rotation);
    } catch (_) {}
  }

  void _toggleInline3d() {
    final next3d = !_inline3d;
    setState(() {
      _inline3d = next3d;
      _inlineZoom = (next3d ? _inlineZoom + 0.8 : _inlineZoom - 0.8)
          .clamp(4.0, 19.0);
    });
    if (!_mapReady) return;
    try {
      final cam = _mapController.camera;
      _mapController.moveAndRotate(cam.center, _inlineZoom, cam.rotation);
    } catch (_) {}
  }

  void _toggleReplay() {
    if (_route.length < 2) return;
    if (_inOutro) {
      _outroController.stop();
      setState(() {
        _inOutro = false;
        _outroExitToNormal = false;
      });
    }
    if (_replaying) {
      _introController.stop();
      _replayController.stop();
      setState(() {
        _inIntro = false;
        _replaying = false;
      });
      return;
    }
    final startingFresh =
        _replayController.value >= 1 || _replayController.value == 0;
    if (startingFresh) {
      _replayController.value = 0;
      _smoothHeading = _targetHeading;
      _inlineZoom = 16.0;
    }
    setState(() {
      _replaying = true;
      _inline3d = true;
    });
    if (_sheetController.isAttached && _sheetExtent > 0.22) {
      _sheetController.animateTo(
        0.16,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
    if (startingFresh && _mapReady) {
      try {
        final cam = _mapController.camera;
        _introFromCenter = cam.center;
        _introFromZoom = cam.zoom;
        _introFromRotation = cam.rotation;
        setState(() => _inIntro = true);
        _introController.forward(from: 0);
        return;
      } catch (_) {}
    }
    _replayController.forward();
  }

  void _resetReplay() {
    _introController.stop();
    _replayController.stop();
    _startOutro(exitToNormal: true);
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

  void _fitRouteToVisibleArea(double extent, Size screenSize) {
    if (!_mapReady || _route.length < 2) return;
    final bottomPad = (screenSize.height * extent) + 28;
    try {
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(_route),
          padding: EdgeInsets.fromLTRB(36, 92, 36, bottomPad),
        ),
      );
    } catch (_) {}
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
    final route = _route;
    final center = route.isEmpty
        ? const LatLng(-0.9492, 100.3543)
        : route[route.length ~/ 2];
    final splits = _splits;
    final screenSize = MediaQuery.sizeOf(context);
    final flyoverMode = _replaying ||
        _inIntro ||
        (_inOutro && !_outroExitToNormal) ||
        (_replayController.value > 0 && !_outroExitToNormal);
    final sheetBottom = flyoverMode ? 0.0 : screenSize.height * _sheetExtent;

    return Scaffold(
      backgroundColor: const Color(0xFFF3EFE6),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: _fullScreenDetailMap(
              context,
              route: route,
              center: center,
              screenSize: screenSize,
            ),
          ),
          // Lapisan gradasi halus di atas agar tulisan KAYUAH tetap terbaca
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 112,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: flyoverMode ? 1 : 0,
                duration: const Duration(milliseconds: 420),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF09111C).withValues(alpha: 0.45),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Tombol atas melayang: selalu menempel di atas (tidak ikut ke tengah)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: flyoverMode
                    ? Center(
                        child: RichText(
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.8,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  color: Color(0x88000000),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            children: [
                              TextSpan(text: 'KA'),
                              TextSpan(
                                text: 'Y',
                                style: TextStyle(color: AppColors.signOrange),
                              ),
                              TextSpan(text: 'UA'),
                              TextSpan(
                                text: 'H',
                                style: TextStyle(color: AppColors.signOrange),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Row(
                        children: [
                          _floatingCircleBtn(
                            icon: Icons.chevron_left_rounded,
                            iconSize: 28,
                            tooltip: 'Kembali',
                            onTap: () => Navigator.of(context).pop(),
                          ),
                          const Spacer(),
                          _floatingCircleBtn(
                            icon: Icons.bookmark_border_rounded,
                            tooltip: 'Studio Bagikan',
                            onTap: _openShareStudio,
                          ),
                          const SizedBox(width: 10),
                          _floatingCircleBtn(
                            icon: Icons.share_outlined,
                            tooltip: 'Bagikan',
                            onTap: _openShareStudio,
                          ),
                        ],
                      ),
              ),
            ),
          ),
          // Tombol Zoom In / Out di sisi kanan dengan animasi masuk/keluar halus
          Positioned(
            right: 16,
            bottom: 138,
            child: SafeArea(
              top: false,
              child: IgnorePointer(
                ignoring: !flyoverMode,
                child: AnimatedOpacity(
                  opacity: flyoverMode ? 1 : 0,
                  duration: const Duration(milliseconds: 360),
                  curve: Curves.easeOutCubic,
                  child: AnimatedSlide(
                    offset: flyoverMode ? Offset.zero : const Offset(0.35, 0),
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutCubic,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Tooltip(
                          message: _inlineSatellite
                              ? 'Ganti ke peta jalan'
                              : 'Ganti ke peta satelit',
                          child: Material(
                            color: _inlineSatellite
                                ? AppColors.signOrange
                                : Colors.white.withValues(alpha: 0.88),
                            shape: const CircleBorder(),
                            elevation: 4,
                            shadowColor: Colors.black.withValues(alpha: 0.2),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => setState(
                                () => _inlineSatellite = !_inlineSatellite,
                              ),
                              child: SizedBox(
                                width: 42,
                                height: 42,
                                child: Icon(
                                  _inlineSatellite
                                      ? Icons.map_outlined
                                      : Icons.satellite_alt_rounded,
                                  color: _inlineSatellite
                                      ? Colors.white
                                      : AppColors.asphalt,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _floatingCircleBtn(
                          icon: Icons.add_rounded,
                          tooltip: 'Perbesar peta',
                          onTap: () => _zoomMapBy(1.0),
                        ),
                        const SizedBox(height: 10),
                        _floatingCircleBtn(
                          icon: Icons.remove_rounded,
                          tooltip: 'Perkecil peta',
                          onTap: () => _zoomMapBy(-1.0),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Kontrol bawah dengan animasi slide & fade in/out
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: SafeArea(
              top: false,
              child: IgnorePointer(
                ignoring: !flyoverMode,
                child: AnimatedOpacity(
                  opacity: flyoverMode ? 1 : 0,
                  duration: const Duration(milliseconds: 360),
                  curve: Curves.easeOutCubic,
                  child: AnimatedSlide(
                    offset: flyoverMode ? Offset.zero : const Offset(0, 0.32),
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    child: _buildInlineReplayBar(),
                  ),
                ),
              ),
            ),
          ),
          // Tombol Start / Play di pojok kiri bawah (sembunyi saat flyover penuh)
          if (route.length >= 2 && !flyoverMode)
            Positioned(
              left: 16,
              bottom: sheetBottom + 14,
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                elevation: 6,
                shadowColor: Colors.black.withValues(alpha: 0.25),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _toggleReplay,
                  child: const SizedBox(
                    width: 52,
                    height: 52,
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: AppColors.asphalt,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ),
          // Sheet geser bawah: saat diturunkan, peta membesar & kamera menyesuaikan
          if (!flyoverMode)
            NotificationListener<DraggableScrollableNotification>(
            onNotification: (notif) {
              if ((notif.extent - _sheetExtent).abs() > 0.01) {
                setState(() => _sheetExtent = notif.extent);
                if (!_replaying && _replayController.value == 0) {
                  _fitRouteToVisibleArea(notif.extent, screenSize);
                }
              }
              return false;
            },
            child: DraggableScrollableSheet(
              controller: _sheetController,
              initialChildSize: 0.56,
              minChildSize: 0.16,
              maxChildSize: 0.92,
              snap: true,
              snapSizes: const [0.16, 0.56, 0.92],
              builder: (context, scrollController) {
                return Container(
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 18,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: scheme.outlineVariant,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      _highlightBanner(context),
                      const SizedBox(height: 16),
                      _header(context),
                      const SizedBox(height: 16),
                      _stravaStatsGrid(context),
                      const SizedBox(height: 18),
                      _replayControls(context),
                      const SizedBox(height: 20),
                      _specRows(context),
                      const SizedBox(height: 28),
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
                      const SizedBox(height: 24),
                      _kudosShareRow(context),
                      const SizedBox(height: 28),
                      const _SectionHeader(title: 'Profil elevasi'),
                      const SizedBox(height: 12),
                      _elevationPanel(context),
                      const SizedBox(height: 28),
                      const _SectionHeader(title: 'Split per kilometer'),
                      const SizedBox(height: 12),
                      _splitsPanel(context, splits),
                      const SizedBox(height: 20),
                      Text(
                        '${_activity.mode.label} · ${_activity.sourceLabel} · '
                        'peta © Mapbox © OpenStreetMap',
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

}
