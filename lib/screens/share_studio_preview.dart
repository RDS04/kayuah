part of 'share_studio_screen.dart';

extension _ShareStudioPreview on _ShareStudioScreenState {
  void _stepTemplate(int delta) {
    final total = _ShareStudioScreenState._templates.length;
    final next = (_templateIndex + delta + total) % total;
    _updateState(() => _templateIndex = next);
  }

  Widget _preview() {
    final screenWidth = MediaQuery.sizeOf(context).width - 32;
    final maxHeight = _template.aspectRatio < 0.7 ? 560.0 : 470.0;
    final width = screenWidth.clamp(0.0, maxHeight * _template.aspectRatio);
    final height = width / _template.aspectRatio;
    final total = _ShareStudioScreenState._templates.length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: (details) {
            final vx = details.primaryVelocity ?? 0;
            if (vx < -220) {
              _stepTemplate(1);
            } else if (vx > 220) {
              _stepTemplate(-1);
            }
          },
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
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
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) {
                    return FadeTransition(opacity: anim, child: child);
                  },
                  child: Stack(
                    key: ValueKey('tpl_$_templateIndex'),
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
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Template sebelumnya',
              onPressed: () => _stepTemplate(-1),
              icon: const Icon(Icons.chevron_left_rounded),
              visualDensity: VisualDensity.compact,
            ),
            Flexible(
              child: Text(
                _template.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Template berikutnya',
              onPressed: () => _stepTemplate(1),
              icon: const Icon(Icons.chevron_right_rounded),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        const SizedBox(height: 4),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: (details) {
            final vx = details.primaryVelocity ?? 0;
            if (vx < -140) {
              _stepTemplate(1);
            } else if (vx > 140) {
              _stepTemplate(-1);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
            child: Builder(
              builder: (context) {
                const maxDots = 5;
                final count = total < maxDots ? total : maxDots;
                var start = _templateIndex - count ~/ 2;
                if (start < 0) start = 0;
                if (start + count > total) start = total - count;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = start; i < start + count; i++)
                      GestureDetector(
                        onTap: () => _updateState(() => _templateIndex = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 3.5),
                          width: i == _templateIndex ? 22 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: i == _templateIndex
                                ? AppColors.signOrange
                                : Theme.of(context)
                                    .colorScheme
                                    .outlineVariant
                                    .withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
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

  List<LatLng> get _routeLatLngs =>
      _activity.points.map((pt) => LatLng(pt.lat, pt.lng)).toList();

  double get _maxElevationMeters {
    if (_activity.points.isEmpty) return _activity.elevationGainMeters;
    var maxEl = _activity.points.first.elevation;
    for (final pt in _activity.points) {
      if (pt.elevation > maxEl) maxEl = pt.elevation;
    }
    return maxEl;
  }

  IconData _modeIcon(ActivityMode mode) => switch (mode) {
        ActivityMode.sepeda => Icons.directions_bike,
        ActivityMode.lari => Icons.directions_run,
        ActivityMode.jalan => Icons.directions_walk,
        ActivityMode.motor => Icons.two_wheeler,
        ActivityMode.mobil => Icons.directions_car,
      };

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
    switch (template.style) {
      case _TemplateStyle.fullMapOverlay:
        return _fullMapOverlayArtwork();
      case _TemplateStyle.asphaltMapCard:
        return _asphaltMapCardArtwork();
      case _TemplateStyle.verticalRouteStack:
        return _verticalRouteStackArtwork();
      case _TemplateStyle.kartuPetaStrava:
        return _kartuPetaStravaArtwork();
      case _TemplateStyle.petaPenuhStrava:
        return _petaPenuhStravaArtwork();
      case _TemplateStyle.kenaikanElevasi:
        return _kenaikanElevasiArtwork();
      case _TemplateStyle.bersepedaTerpanjang:
        return _bersepedaTerpanjangArtwork();
      case _TemplateStyle.twentyK:
        return _twentyKArtwork();
      case _TemplateStyle.pendakianTerbesar:
        return _pendakianTerbesarArtwork();
      case _TemplateStyle.waktuMulai:
        return _waktuMulaiArtwork();
      case _TemplateStyle.lokasi:
        return _lokasiArtwork();
      case _TemplateStyle.statistik3:
        return _statistik3Artwork();
      case _TemplateStyle.statistik6:
        return _statistik6Artwork();
      case _TemplateStyle.ruteStatistik:
        return _ruteStatistikArtwork();
      case _TemplateStyle.ruteSaja:
        return _ruteSajaArtwork();
      case _TemplateStyle.tiketMinggu:
        return _tiketMingguArtwork();
      case _TemplateStyle.ruteTeksKanan:
        return _ruteTeksKananArtwork();
      case _TemplateStyle.daftarRute:
        return _daftarRuteArtwork();
      case _TemplateStyle.daftarBawah:
        return _daftarBawahArtwork();
      case _TemplateStyle.vertikalRute:
        return _vertikalRuteArtwork();
      case _TemplateStyle.vertikalTengah:
        return _vertikalTengahArtwork();
      case _TemplateStyle.kapsul:
        return _kapsulArtwork();
      case _TemplateStyle.besar3Rute:
        return _besar3RuteArtwork();
      case _TemplateStyle.standard:
        break;
    }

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
                              'KAYUAH PADANG',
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
                          color: _customRouteColor ?? accent,
                          strokeWidth: 7 * scale,
                          useRainbowGradient: _customRouteColor == null,
                          neonEnabled: _neonEnabled,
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

  Widget _routeColorPicker() {
    const swatches = <(String, Color?)>[
      ('Neon', null),
      ('Oranye', AppColors.signOrange),
      ('Cyan', Color(0xFF00F5D4)),
      ('Hijau', Color(0xFF9EF01A)),
      ('Merah', Color(0xFFFF4D6D)),
      ('Ungu', Color(0xFFA855F7)),
      ('Emas', Color(0xFFFFBE0B)),
      ('Putih', Colors.white),
      ('Hitam', AppColors.asphalt),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle(title: 'Warna rute'),
        const SizedBox(height: 10),
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: swatches.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final item = swatches[index];
              final selected = _customRouteColor == item.$2;
              final swatchColor = item.$2;
              return Tooltip(
                message: item.$1,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _updateState(() => _customRouteColor = item.$2),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: swatchColor == null
                          ? const SweepGradient(
                              colors: [
                                Color(0xFF00F5D4),
                                Color(0xFF38BDF8),
                                Color(0xFFA855F7),
                                Color(0xFFFF4D6D),
                                Color(0xFFFFBE0B),
                                Color(0xFF00F5D4),
                              ],
                            )
                          : null,
                      color: swatchColor,
                      border: Border.all(
                        color: selected
                            ? AppColors.signOrange
                            : Theme.of(context).colorScheme.outlineVariant,
                        width: selected ? 3 : 1.5,
                      ),
                    ),
                    child: selected
                        ? Icon(
                            Icons.check_rounded,
                            size: 20,
                            color: swatchColor == Colors.white ||
                                    swatchColor == const Color(0xFFFFBE0B) ||
                                    swatchColor == const Color(0xFF9EF01A) ||
                                    swatchColor == const Color(0xFF00F5D4)
                                ? AppColors.asphalt
                                : Colors.white,
                          )
                        : null,
                  ),
                ),
              );
            },
          ),
        ),
      ],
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

class _OrangeRibbonPainter extends CustomPainter {
  const _OrangeRibbonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.signOrange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 36
      ..strokeCap = StrokeCap.round;

    final ribbon = Path()
      ..moveTo(-20, size.height * 0.24)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.08,
        size.width * 0.45,
        -20,
      );
    canvas.drawPath(ribbon, paint);

    final ribbon2 = Path()
      ..moveTo(size.width * 0.55, size.height * 0.14)
      ..quadraticBezierTo(
        size.width * 0.85,
        size.height * 0.18,
        size.width + 30,
        size.height * 0.10,
      );
    canvas.drawPath(ribbon2, paint..strokeWidth = 28);
  }

  @override
  bool shouldRepaint(_OrangeRibbonPainter oldDelegate) => false;
}
