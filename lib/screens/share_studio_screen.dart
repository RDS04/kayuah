import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/activity.dart';
import '../models/activity_mode.dart';
import '../services/mapbox_config.dart';
import '../services/offline_tile_provider.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_widgets.dart';

part 'share_studio_templates.dart';
part 'share_studio_strava_templates.dart';
part 'share_studio_preview.dart';

enum _PreviewBackdrop { transparan, fotoGelap, fotoTerang }
enum _PhotoPlacement { sudut, latarPenuh, tanpaFoto }

enum _TemplateStyle {
  standard,
  fullMapOverlay,
  asphaltMapCard,
  verticalRouteStack,
  kartuPetaStrava,
  petaPenuhStrava,
  kenaikanElevasi,
  bersepedaTerpanjang,
  twentyK,
  pendakianTerbesar,
  waktuMulai,
  lokasi,
  statistik3,
  statistik6,
  ruteStatistik,
  ruteSaja,
  tiketMinggu,
  ruteTeksKanan,
  daftarRute,
  daftarBawah,
  vertikalRute,
  vertikalTengah,
  kapsul,
  besar3Rute,
}

class _ShareTemplate {
  final String name;
  final Color? background;
  final Color foreground;
  final Color accent;
  final double aspectRatio;
  final bool transparent;
  final bool photoFull;
  final _TemplateStyle style;

  const _ShareTemplate({
    required this.name,
    required this.background,
    required this.foreground,
    required this.accent,
    this.aspectRatio = 0.8,
    this.transparent = false,
    this.photoFull = false,
    this.style = _TemplateStyle.standard,
  });
}

class ShareStudioScreen extends StatefulWidget {
  final ActivityModel activity;
  final AppSettings settings;

  const ShareStudioScreen({
    super.key,
    required this.activity,
    required this.settings,
  });

  @override
  State<ShareStudioScreen> createState() => _ShareStudioScreenState();
}

class _ShareStudioScreenState extends State<ShareStudioScreen> {
  final GlobalKey _boundaryKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();
  int _templateIndex = 0;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
  _PreviewBackdrop _backdrop = _PreviewBackdrop.transparan;
  _PhotoPlacement _photoPlacement = _PhotoPlacement.sudut;
  Color? _customRouteColor;
  bool _neonEnabled = true;
  bool _transparentTextDark = false;
  bool _showTemplateGrid = false;
  bool _exporting = false;

  void _updateState(VoidCallback fn) => setState(fn);

  final Map<String, bool> _showStats = {
    'energi': true,
    'waktu': true,
    'rataRata': true,
    'maks': true,
    'elevasi': true,
    'pace': true,
  };

  static const _templates = [
    // 20 template gaya Strava baru (PNG transparan 9:16 & kartu peta)
    _ShareTemplate(
      name: '1. Kartu Peta',
      background: Color(0xFF141514),
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      style: _TemplateStyle.kartuPetaStrava,
    ),
    _ShareTemplate(
      name: '2. Peta Penuh',
      background: Color(0xFF1A1D1A),
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      style: _TemplateStyle.petaPenuhStrava,
    ),
    _ShareTemplate(
      name: '3. Kenaikan Elevasi',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.kenaikanElevasi,
    ),
    _ShareTemplate(
      name: '4. Terpanjang',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.bersepedaTerpanjang,
    ),
    _ShareTemplate(
      name: '5. 20K',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.twentyK,
    ),
    _ShareTemplate(
      name: '6. Pendakian',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.pendakianTerbesar,
    ),
    _ShareTemplate(
      name: '7. Waktu Mulai',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.waktuMulai,
    ),
    _ShareTemplate(
      name: '8. Lokasi',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.lokasi,
    ),
    _ShareTemplate(
      name: '9. Statistik 3',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.statistik3,
    ),
    _ShareTemplate(
      name: '10. Statistik 6',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.statistik6,
    ),
    _ShareTemplate(
      name: '11. Rute + Statistik',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.ruteStatistik,
    ),
    _ShareTemplate(
      name: '12. Rute Saja',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.ruteSaja,
    ),
    _ShareTemplate(
      name: '13. Tiket Minggu',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.tiketMinggu,
    ),
    _ShareTemplate(
      name: '14. Rute Teks Kanan',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.ruteTeksKanan,
    ),
    _ShareTemplate(
      name: '15. Daftar Rute',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.daftarRute,
    ),
    _ShareTemplate(
      name: '16. Daftar Bawah',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.daftarBawah,
    ),
    _ShareTemplate(
      name: '17. Vertikal Rute',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.vertikalRute,
    ),
    _ShareTemplate(
      name: '18. Vertikal Tengah',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.vertikalTengah,
    ),
    _ShareTemplate(
      name: '19. Kapsul',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.kapsul,
    ),
    _ShareTemplate(
      name: '20. Besar 3 + Rute',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.besar3Rute,
    ),
    _ShareTemplate(
      name: 'Peta Penuh 9:16',
      background: Color(0xFF1A1D1A),
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      style: _TemplateStyle.fullMapOverlay,
    ),
    _ShareTemplate(
      name: 'Kartu Peta Aspal',
      background: Color(0xFF121312),
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      style: _TemplateStyle.asphaltMapCard,
    ),
    _ShareTemplate(
      name: 'Rute Vertikal 9:16',
      background: Colors.black,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      style: _TemplateStyle.verticalRouteStack,
    ),
    _ShareTemplate(
      name: 'Transparan Putih',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      transparent: true,
      style: _TemplateStyle.verticalRouteStack,
    ),
    _ShareTemplate(
      name: 'Transparan Hitam',
      background: null,
      foreground: Colors.black,
      accent: AppColors.signOrange,
      transparent: true,
      style: _TemplateStyle.verticalRouteStack,
    ),
    _ShareTemplate(
      name: 'Story Transparan 9:16',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
      style: _TemplateStyle.verticalRouteStack,
    ),
    _ShareTemplate(
      name: 'Kertas Peta',
      background: AppColors.pagi,
      foreground: AppColors.asphalt,
      accent: AppColors.signOrange,
    ),
    _ShareTemplate(
      name: 'Rambu Oranye',
      background: AppColors.signOrange,
      foreground: Colors.white,
      accent: AppColors.asphalt,
    ),
    _ShareTemplate(
      name: 'Aspal Malam',
      background: AppColors.asphalt,
      foreground: AppColors.cream,
      accent: AppColors.signOrangeSoft,
    ),
    _ShareTemplate(
      name: 'Hijau Hutan',
      background: AppColors.forest,
      foreground: Colors.white,
      accent: Color(0xFFF2B544),
    ),
    _ShareTemplate(
      name: 'Minimal Lebar',
      background: Colors.white,
      foreground: AppColors.asphalt,
      accent: AppColors.signOrange,
      aspectRatio: 1.91,
    ),
    _ShareTemplate(
      name: 'Foto Aktivitas',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      photoFull: true,
    ),
  ];

  _ShareTemplate get _template => _templates[_templateIndex];
  ActivityModel get _activity => widget.activity;

  String get _energyLabel => _activity.isVehicle ? 'Estimasi BBM' : 'Kalori';
  String get _energyValue => _activity.isVehicle
      ? '${formatDecimal(_activity.fuelLiters, digits: 2)} L'
      : '${formatNumber(_activity.caloriesForWeight(widget.settings.currentWeightKg))} kkal';

  List<(String, String, String)> get _stats {
    final all = <(String, String, String)>[
      ('energi', _energyLabel, _energyValue),
      ('waktu', 'Waktu', formatDuration(_activity.durationSeconds)),
      ('rataRata', 'Rata-rata', formatSpeed(_activity.avgSpeedKmh)),
      ('maks', 'Maks', formatSpeed(_activity.maxSpeedKmh)),
      (
        'elevasi',
        'Elevasi',
        '${_activity.elevationGainMeters.toStringAsFixed(0)} m',
      ),
      ('pace', 'Pace', formatPace(_activity.paceSecondsPerKm)),
    ];
    return all.where((stat) => _showStats[stat.$1] ?? false).toList();
  }

  Future<File?> _capturePng() async {
    final boundary = _boundaryKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return null;
    final dir = await getApplicationDocumentsDirectory();
    final file = File(
      p.join(
        dir.path,
        'kayuh-bagikan-${DateTime.now().millisecondsSinceEpoch}.png',
      ),
    );
    await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
    return file;
  }

  Future<void> _exportPng() async {
    setState(() => _exporting = true);
    try {
      final file = await _capturePng();
      if (file == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PNG belum bisa dibuat.')),
        );
        return;
      }
      var savedToGallery = false;
      if (!Platform.isIOS) {
        try {
          final fileName = 'kayuah-${DateTime.now().millisecondsSinceEpoch}.png';
          final ok = await const MethodChannel('com.kayuh.kayuh/update')
              .invokeMethod<bool>('saveImageToGallery', {
            'path': file.path,
            'name': fileName,
          });
          savedToGallery = ok == true;
        } catch (_) {}
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedToGallery
                ? 'Gambar tersimpan di Galeri (Album Kayuah).'
                : 'PNG tersimpan: ${file.path}',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ekspor PNG gagal: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _sharePng() async {
    setState(() => _exporting = true);
    try {
      final file = await _capturePng();
      if (file == null) throw Exception('Gambar belum siap.');
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text:
            '${_activity.title} · ${formatDistance(_activity.distanceMeters)} · ${formatDuration(_activity.durationSeconds)} · Kayuh Padang',
        subject: 'Bagikan aktivitas Kayuh',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bagikan gagal: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Widget _studioCard({required Widget child}) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.72),
        ),
      ),
      child: child,
    );
  }

  Widget _studioLabel(String title, {String? subtitle}) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.1,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Widget _pillSelector<T>({
    required List<(T, String)> items,
    required T selected,
    required ValueChanged<T> onChanged,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(item.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: item.$1 == selected
                        ? AppColors.asphalt
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    item.$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: item.$1 == selected
                          ? Colors.white
                          : scheme.onSurface.withValues(alpha: 0.78),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statToggleChip(String label, bool active, ValueChanged<bool> onTap) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () => onTap(!active),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active
              ? AppColors.signOrange.withValues(alpha: 0.12)
              : scheme.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active
                ? AppColors.signOrange.withValues(alpha: 0.65)
                : scheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              active ? Icons.check_rounded : Icons.add_rounded,
              size: 14,
              color: active ? AppColors.signOrange : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active ? AppColors.asphalt : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Studio Bagikan'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () =>
                  setState(() => _showTemplateGrid = !_showTemplateGrid),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _showTemplateGrid
                      ? AppColors.signOrange
                      : scheme.surfaceContainerHighest.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _showTemplateGrid
                        ? AppColors.signOrange
                        : scheme.outlineVariant,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _showTemplateGrid
                          ? Icons.style_rounded
                          : Icons.grid_view_rounded,
                      size: 15,
                      color:
                          _showTemplateGrid ? Colors.white : scheme.onSurface,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _showTemplateGrid ? 'Editor' : 'Template',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color:
                            _showTemplateGrid ? Colors.white : scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: KayuhBackground(
        seed: 3,
        child: _showTemplateGrid
            ? GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                itemCount: _templates.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.72,
                ),
                itemBuilder: (context, index) {
                  final tpl = _templates[index];
                  final selected = index == _templateIndex;
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      setState(() {
                        _templateIndex = index;
                        _showTemplateGrid = false;
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: selected
                              ? AppColors.signOrange
                              : scheme.outlineVariant.withValues(alpha: 0.75),
                          width: selected ? 2.2 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(14),
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (tpl.transparent)
                                    const ColoredBox(
                                      color: Color(0xFF1F2224),
                                      child: Checkerboard(),
                                    )
                                  else if (tpl.photoFull)
                                    const SamplePhotoArtwork()
                                  else
                                    ColoredBox(
                                      color: tpl.background ??
                                          const Color(0xFF141514),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: CustomPaint(
                                      painter: RoutePainter(
                                        points: _activity.points,
                                        color: _customRouteColor ?? tpl.accent,
                                        strokeWidth: 4,
                                        showMarkers: false,
                                        useRainbowGradient:
                                            _customRouteColor == null,
                                        neonEnabled: _neonEnabled,
                                      ),
                                    ),
                                  ),
                                  if (selected)
                                    const Positioned(
                                      right: 8,
                                      top: 8,
                                      child: CircleAvatar(
                                        radius: 12,
                                        backgroundColor: AppColors.signOrange,
                                        child: Icon(
                                          Icons.check_rounded,
                                          color: Colors.white,
                                          size: 15,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                            child: Text(
                              tpl.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: selected
                                    ? FontWeight.w900
                                    : FontWeight.w700,
                                color: selected
                                    ? AppColors.signOrange
                                    : scheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              )
            : ListView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
          children: [
            _preview(),
            const SizedBox(height: 18),
            // Card 1: Gaya rute + toggle Efek Neon
            _studioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _routeColorPicker(),
                  const SizedBox(height: 12),
                  Divider(
                    height: 1,
                    color: scheme.outlineVariant.withValues(alpha: 0.55),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 18,
                        color: AppColors.signOrange,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Efek neon rute',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Cahaya glow mengikuti warna rute pilihan',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: _neonEnabled,
                        activeTrackColor: AppColors.signOrange,
                        onChanged: (v) => setState(() => _neonEnabled = v),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Card 2: Pratinjau latar & foto aktivitas
            _studioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _studioLabel('Pratinjau latar'),
                  const SizedBox(height: 8),
                  _pillSelector<_PreviewBackdrop>(
                    items: const [
                      (_PreviewBackdrop.transparan, 'Transparan'),
                      (_PreviewBackdrop.fotoGelap, 'Gelap'),
                      (_PreviewBackdrop.fotoTerang, 'Terang'),
                    ],
                    selected: _backdrop,
                    onChanged: (v) => setState(() => _backdrop = v),
                  ),
                  const SizedBox(height: 14),
                  _studioLabel('Foto aktivitas'),
                  const SizedBox(height: 8),
                  _pillSelector<_PhotoPlacement>(
                    items: const [
                      (_PhotoPlacement.sudut, 'Sudut'),
                      (_PhotoPlacement.latarPenuh, 'Penuh'),
                      (_PhotoPlacement.tanpaFoto, 'Tanpa foto'),
                    ],
                    selected: _photoPlacement,
                    onChanged: (v) => setState(() => _photoPlacement = v),
                  ),
                  if (_template.transparent) ...[
                    const SizedBox(height: 14),
                    _studioLabel('Warna teks transparan'),
                    const SizedBox(height: 8),
                    _pillSelector<bool>(
                      items: const [
                        (false, 'Putih'),
                        (true, 'Hitam'),
                      ],
                      selected: _transparentTextDark,
                      onChanged: (v) =>
                          setState(() => _transparentTextDark = v),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Card 3: Statistik yang ditampilkan
            _studioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _studioLabel(
                    'Statistik yang ditampilkan',
                    subtitle: 'Jarak utama selalu tampil.',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final entry in const [
                        ('energi', 'Kalori / BBM'),
                        ('waktu', 'Waktu'),
                        ('rataRata', 'Rata-rata'),
                        ('maks', 'Maks'),
                        ('elevasi', 'Elevasi'),
                        ('pace', 'Pace'),
                      ])
                        _statToggleChip(
                          entry.$2,
                          _showStats[entry.$1] ?? false,
                          (v) => setState(() => _showStats[entry.$1] = v),
                        ),
                      _statToggleChip(
                        'Neon',
                        _neonEnabled,
                        (v) => setState(() => _neonEnabled = v),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // Bar tombol aksi: Unduh & Bagikan satu baris rapi
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _exporting ? null : _exportPng,
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: BorderSide(color: scheme.outlineVariant),
                      ),
                      icon: const Icon(Icons.download_rounded, size: 19),
                      label: const Text(
                        'Unduh',
                        maxLines: 1,
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: _exporting ? null : _sharePng,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.signOrange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: _exporting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.share_rounded, size: 19),
                      label: const Text(
                        'Bagikan PNG',
                        maxLines: 1,
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _template.transparent
                  ? 'PNG transparan tersimpan di Galeri (Album Kayuah).'
                  : 'Resolusi 3× · tersimpan otomatis ke Galeri (Album Kayuah).',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 11.5,
              ),
            ),
            const SizedBox(height: 22),
            _studioLabel(
              'Semua template (${_templates.length})',
              subtitle: 'Ketuk kartu untuk memilih template.',
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _templates.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              itemBuilder: (context, index) {
                final tpl = _templates[index];
                final selected = index == _templateIndex;
                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    setState(() => _templateIndex = index);
                    if (_scrollController.hasClients) {
                      _scrollController.animateTo(
                        0,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected
                            ? AppColors.signOrange
                            : scheme.outlineVariant.withValues(alpha: 0.75),
                        width: selected ? 2.2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(14),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (tpl.transparent)
                                  const ColoredBox(
                                    color: Color(0xFF1F2224),
                                    child: Checkerboard(),
                                  )
                                else if (tpl.photoFull)
                                  const SamplePhotoArtwork()
                                else
                                  ColoredBox(
                                    color: tpl.background ??
                                        const Color(0xFF141514),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: CustomPaint(
                                    painter: RoutePainter(
                                      points: _activity.points,
                                      color: _customRouteColor ?? tpl.accent,
                                      strokeWidth: 4,
                                      showMarkers: false,
                                      useRainbowGradient:
                                          _customRouteColor == null,
                                      neonEnabled: _neonEnabled,
                                    ),
                                  ),
                                ),
                                if (selected)
                                  const Positioned(
                                    right: 8,
                                    top: 8,
                                    child: CircleAvatar(
                                      radius: 12,
                                      backgroundColor: AppColors.signOrange,
                                      child: Icon(
                                        Icons.check_rounded,
                                        color: Colors.white,
                                        size: 15,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                          child: Text(
                            tpl.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight:
                                  selected ? FontWeight.w900 : FontWeight.w700,
                              color: selected
                                  ? AppColors.signOrange
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

}
