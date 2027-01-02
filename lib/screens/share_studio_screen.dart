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
part 'share_studio_preview.dart';

enum _PreviewBackdrop { transparan, fotoGelap, fotoTerang }
enum _PhotoPlacement { sudut, latarPenuh, tanpaFoto }

enum _TemplateStyle {
  standard,
  fullMapOverlay,
  asphaltMapCard,
  verticalRouteStack,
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
  int _templateIndex = 0;
  _PreviewBackdrop _backdrop = _PreviewBackdrop.transparan;
  _PhotoPlacement _photoPlacement = _PhotoPlacement.sudut;
  Color? _customRouteColor;
  bool _neonEnabled = true;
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
      name: 'Transparan Aspal',
      background: null,
      foreground: AppColors.asphalt,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Studio Bagikan')),
      body: KayuhBackground(
        seed: 3,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            const SectionTitle(
              title: 'Pilih template',
              subtitle:
                  'Geser kiri/kanan pada pratinjau untuk mengganti template.',
            ),
            const SizedBox(height: 14),
            _preview(),
            const SizedBox(height: 18),
            _routeColorPicker(),
            const SizedBox(height: 18),
            const SectionTitle(title: 'Pratinjau latar'),
            const SizedBox(height: 10),
            SegmentedButton<_PreviewBackdrop>(
              segments: const [
                ButtonSegment(
                  value: _PreviewBackdrop.transparan,
                  label: Text('Transparan'),
                ),
                ButtonSegment(
                  value: _PreviewBackdrop.fotoGelap,
                  label: Text('Foto gelap'),
                ),
                ButtonSegment(
                  value: _PreviewBackdrop.fotoTerang,
                  label: Text('Foto terang'),
                ),
              ],
              selected: {_backdrop},
              onSelectionChanged: (value) {
                setState(() => _backdrop = value.first);
              },
            ),
            const SizedBox(height: 18),
            const SectionTitle(title: 'Foto aktivitas'),
            const SizedBox(height: 10),
            SegmentedButton<_PhotoPlacement>(
              segments: const [
                ButtonSegment(
                  value: _PhotoPlacement.sudut,
                  label: Text('Foto sudut'),
                ),
                ButtonSegment(
                  value: _PhotoPlacement.latarPenuh,
                  label: Text('Latar penuh'),
                ),
                ButtonSegment(
                  value: _PhotoPlacement.tanpaFoto,
                  label: Text('Tanpa foto'),
                ),
              ],
              selected: {_photoPlacement},
              onSelectionChanged: (value) {
                setState(() => _photoPlacement = value.first);
              },
            ),
            const SizedBox(height: 18),
            const SectionTitle(
              title: 'Statistik yang ditampilkan',
              subtitle: 'Jarak besar selalu tampil.',
            ),
            const SizedBox(height: 10),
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
                  FilterChip(
                    label: Text(entry.$2),
                    selected: _showStats[entry.$1] ?? false,
                    onSelected: (value) {
                      setState(() => _showStats[entry.$1] = value);
                    },
                  ),
                FilterChip(
                  label: const Text('Neon'),
                  selected: _neonEnabled,
                  onSelected: (value) {
                    setState(() => _neonEnabled = value);
                  },
                ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _exporting ? null : _exportPng,
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Ekspor PNG'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _exporting ? null : _sharePng,
                    icon: _exporting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.share_outlined),
                    label: const Text('Bagikan PNG'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _template.transparent
                  ? 'Template ini diekspor sebagai PNG dengan latar benar-benar transparan.'
                  : 'PNG diekspor pada resolusi 3× ukuran pratinjau.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

}
