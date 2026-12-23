import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/activity.dart';
import '../models/activity_mode.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_widgets.dart';

enum _PreviewBackdrop { transparan, fotoGelap, fotoTerang }
enum _PhotoPlacement { sudut, latarPenuh, tanpaFoto }

class _ShareTemplate {
  final String name;
  final Color? background;
  final Color foreground;
  final Color accent;
  final double aspectRatio;
  final bool transparent;
  final bool photoFull;

  const _ShareTemplate({
    required this.name,
    required this.background,
    required this.foreground,
    required this.accent,
    this.aspectRatio = 0.8,
    this.transparent = false,
    this.photoFull = false,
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
  bool _exporting = false;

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
      name: 'Transparan Putih',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      transparent: true,
    ),
    _ShareTemplate(
      name: 'Transparan Aspal',
      background: null,
      foreground: AppColors.asphalt,
      accent: AppColors.signOrange,
      transparent: true,
    ),
    _ShareTemplate(
      name: 'Story Transparan 9:16',
      background: null,
      foreground: Colors.white,
      accent: AppColors.signOrange,
      aspectRatio: 9 / 16,
      transparent: true,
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            file == null
                ? 'PNG belum bisa dibuat.'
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
                  'Rute transparan dan statistikmu, siap ditempel di foto atau story.',
            ),
            const SizedBox(height: 14),
            _preview(),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _templates.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.92,
              ),
              itemBuilder: (context, index) {
                final template = _templates[index];
                final selected = index == _templateIndex;
                return InkWell(
                  onTap: () => setState(() => _templateIndex = index),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected
                            ? AppColors.signOrange
                            : Theme.of(context).colorScheme.outlineVariant,
                        width: selected ? 2.2 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (template.transparent)
                                  const Checkerboard()
                                else if (template.photoFull)
                                  const SamplePhotoArtwork()
                                else
                                  ColoredBox(color: template.background!),
                                Padding(
                                  padding: const EdgeInsets.all(7),
                                  child: CustomPaint(
                                    painter: RoutePainter(
                                      points: _activity.points,
                                      color: template.accent,
                                      strokeWidth: 3.5,
                                      showMarkers: false,
                                    ),
                                  ),
                                ),
                                if (selected)
                                  const Positioned(
                                    right: 4,
                                    top: 4,
                                    child: Icon(
                                      Icons.check_circle,
                                      color: AppColors.signOrange,
                                      size: 19,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          template.name,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                selected ? FontWeight.w900 : FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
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

  Widget _preview() {
    final screenWidth = MediaQuery.sizeOf(context).width - 32;
    final maxHeight = _template.aspectRatio < 0.7 ? 560.0 : 470.0;
    final width = screenWidth.clamp(0.0, maxHeight * _template.aspectRatio);
    final height = width / _template.aspectRatio;

    return Center(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Latar pratinjau berada DI LUAR RepaintBoundary, sehingga
              // kotak-kotak/foto pratinjau tidak ikut masuk PNG transparan.
              if (_template.transparent) _backdropWidget(),
              RepaintBoundary(
                key: _boundaryKey,
                child: _artwork(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _backdropWidget() {
    return switch (_backdrop) {
      _PreviewBackdrop.transparan => const Checkerboard(),
      _PreviewBackdrop.fotoGelap => Stack(
          fit: StackFit.expand,
          children: [
            const SamplePhotoArtwork(),
            ColoredBox(color: Colors.black.withValues(alpha: 0.48)),
          ],
        ),
      _PreviewBackdrop.fotoTerang => Stack(
          fit: StackFit.expand,
          children: [
            const SamplePhotoArtwork(),
            ColoredBox(color: Colors.white.withValues(alpha: 0.28)),
          ],
        ),
    };
  }

  Widget _photoWidget() {
    if (_activity.hasSamplePhoto || !_activity.hasPhoto) {
      return const SamplePhotoArtwork();
    }
    return Image.file(
      File(_activity.photoPath!),
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const SamplePhotoArtwork(),
    );
  }

  Widget _artwork() {
    final template = _template;
    final photoFull =
        template.photoFull || _photoPlacement == _PhotoPlacement.latarPenuh;
    final showCornerPhoto =
        !photoFull && _photoPlacement == _PhotoPlacement.sudut;
    final foreground = photoFull ? Colors.white : template.foreground;
    final accent = template.accent;

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 360).clamp(0.72, 1.15);
        return Stack(
          fit: StackFit.expand,
          children: [
            if (photoFull) ...[
              _photoWidget(),
              ColoredBox(color: Colors.black.withValues(alpha: 0.28)),
            ] else if (!template.transparent)
              ColoredBox(color: template.background!),
            if (template.name == 'Kertas Peta')
              const Positioned.fill(child: _MapPaperLines()),
            Padding(
              padding: EdgeInsets.all(22 * scale),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      KayuhLogo(
                        size: 48 * scale,
                        signColor: template.name == 'Rambu Oranye'
                            ? AppColors.asphalt
                            : AppColors.signOrange,
                      ),
                      SizedBox(width: 10 * scale),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'KAYUH PADANG',
                              style: TextStyle(
                                color: foreground,
                                fontSize: 15 * scale,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.6,
                              ),
                            ),
                            Text(
                              '${_activity.mode.label} · ${formatDateTime(_activity.startTime)}',
                              style: TextStyle(
                                color: foreground.withValues(alpha: 0.82),
                                fontSize: 12 * scale,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (showCornerPhoto)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14 * scale),
                          child: SizedBox(
                            width: 74 * scale,
                            height: 74 * scale,
                            child: _photoWidget(),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 10 * scale),
                  Text(
                    _activity.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 20 * scale,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 8 * scale),
                      child: CustomPaint(
                        painter: RoutePainter(
                          points: _activity.points,
                          color: accent,
                          strokeWidth: 7 * scale,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                  Text(
                    formatDistance(_activity.distanceMeters),
                    style: TextStyle(
                      color: foreground,
                      fontSize: 48 * scale,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.2,
                      height: 0.95,
                    ),
                  ),
                  SizedBox(height: 8 * scale),
                  Wrap(
                    spacing: 16 * scale,
                    runSpacing: 8 * scale,
                    children: [
                      for (final stat in _stats)
                        SizedBox(
                          width: 96 * scale,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                stat.$2,
                                style: TextStyle(
                                  color: foreground.withValues(alpha: 0.78),
                                  fontSize: 11 * scale,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                stat.$3,
                                style: TextStyle(
                                  color: foreground,
                                  fontSize: 17 * scale,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MapPaperLines extends StatelessWidget {
  const _MapPaperLines();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _MapPaperPainter());
  }
}

class _MapPaperPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.forest.withValues(alpha: 0.12)
      ..strokeWidth = 1.2;
    for (var x = 0.0; x < size.width; x += 42) {
      canvas.drawLine(Offset(x, 0), Offset(x - 18, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += 42) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 12), paint);
    }
    canvas.drawCircle(
      Offset(size.width * 0.82, size.height * 0.22),
      size.shortestSide * 0.16,
      Paint()..color = AppColors.leaf.withValues(alpha: 0.18),
    );
    final river = Path()
      ..moveTo(size.width * 0.68, 0)
      ..cubicTo(
        size.width * 0.58,
        size.height * 0.35,
        size.width * 0.86,
        size.height * 0.62,
        size.width * 0.72,
        size.height,
      );
    canvas.drawPath(
      river,
      Paint()
        ..color = AppColors.river.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = ui.StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_MapPaperPainter oldDelegate) => false;
}
