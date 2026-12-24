part of 'kayuh_widgets.dart';

class ModePicker extends StatelessWidget {
  final ActivityMode selected;
  final ValueChanged<ActivityMode>? onChanged;
  final bool compact;

  const ModePicker({
    super.key,
    required this.selected,
    required this.onChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final mode in ActivityMode.values)
          Expanded(
            child: InkWell(
              onTap: onChanged == null ? null : () => onChanged!(mode),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: compact ? 48 : 56,
                      height: compact ? 60 : 70,
                      transform: Matrix4.translationValues(
                        0,
                        mode == selected ? -3 : 0,
                        0,
                      ),
                      child: ClipPath(
                        clipper: const DiamondClipper(),
                        child: Container(
                          color: mode == selected
                              ? AppColors.signOrange
                              : (dark ? AppColors.senjaCard : Colors.white),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _DiamondOutlinePainter(
                                    color: mode == selected
                                        ? Colors.white.withValues(alpha: 0.85)
                                        : scheme.outline,
                                  ),
                                ),
                              ),
                              ModePictogram(
                                mode: mode,
                                size: compact ? 31 : 36,
                                color: mode == selected
                                    ? Colors.white
                                    : scheme.onSurface,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      mode.label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: compact ? 11 : 12,
                        fontWeight:
                            mode == selected ? FontWeight.w900 : FontWeight.w700,
                        color: mode == selected
                            ? AppColors.signOrange
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      width: 22,
                      height: 3,
                      decoration: BoxDecoration(
                        color: mode == selected
                            ? AppColors.signOrange
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DiamondOutlinePainter extends CustomPainter {
  final Color color;
  const _DiamondOutlinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, size.height * 0.07)
      ..lineTo(size.width * 0.92, size.height / 2)
      ..lineTo(size.width / 2, size.height * 0.93)
      ..lineTo(size.width * 0.08, size.height / 2)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(_DiamondOutlinePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Ilustrasi foto contoh flat: pantai, bukit, jalan, dan sepeda.
class SamplePhotoArtwork extends StatelessWidget {
  final BoxFit fit;
  const SamplePhotoArtwork({super.key, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SamplePhotoPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _SamplePhotoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFDCEEDF),
    );
    canvas.drawCircle(
      Offset(size.width * 0.82, size.height * 0.18),
      size.shortestSide * 0.09,
      Paint()..color = const Color(0xFFF2B544),
    );

    final sea = Path()
      ..moveTo(0, size.height * 0.48)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.40,
        size.width,
        size.height * 0.50,
      )
      ..lineTo(size.width, size.height * 0.68)
      ..lineTo(0, size.height * 0.68)
      ..close();
    canvas.drawPath(sea, Paint()..color = AppColors.river);

    final hill = Path()
      ..moveTo(0, size.height * 0.62)
      ..quadraticBezierTo(
        size.width * 0.30,
        size.height * 0.34,
        size.width * 0.58,
        size.height * 0.62,
      )
      ..lineTo(0, size.height * 0.72)
      ..close();
    canvas.drawPath(hill, Paint()..color = AppColors.forest);

    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.68, size.width, size.height * 0.32),
      Paint()..color = const Color(0xFFE8DCC2),
    );
    final road = Path()
      ..moveTo(0, size.height * 0.88)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.74,
        size.width,
        size.height * 0.84,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(road, Paint()..color = AppColors.asphalt);

    final dashPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = math.max(2, size.shortestSide * 0.012)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final x = size.width * (0.06 + i * 0.17);
      final y = size.height * (0.90 - (i.isEven ? 0.015 : 0));
      canvas.drawLine(Offset(x, y), Offset(x + size.width * 0.07, y - 3), dashPaint);
    }

    drawBicycle(
      canvas,
      Rect.fromLTWH(
        size.width * 0.30,
        size.height * 0.48,
        size.width * 0.42,
        size.height * 0.34,
      ),
      color: AppColors.asphalt,
      frameColor: AppColors.signOrange,
      strokeWidth: math.max(3, size.shortestSide * 0.018),
    );
  }

  @override
  bool shouldRepaint(_SamplePhotoPainter oldDelegate) => false;
}

/// Painter rute transparan untuk detail/bagikan.
class RoutePainter extends CustomPainter {
  final List<TrackPoint> points;
  final Color color;
  final double strokeWidth;
  final bool showMarkers;

  const RoutePainter({
    required this.points,
    required this.color,
    this.strokeWidth = 6,
    this.showMarkers = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    var minLat = points.first.lat;
    var maxLat = points.first.lat;
    var minLng = points.first.lng;
    var maxLng = points.first.lng;
    for (final p in points) {
      minLat = math.min(minLat, p.lat);
      maxLat = math.max(maxLat, p.lat);
      minLng = math.min(minLng, p.lng);
      maxLng = math.max(maxLng, p.lng);
    }
    final midLatRad = ((minLat + maxLat) / 2) * math.pi / 180;
    final cosLat = math.cos(midLatRad).abs().clamp(0.1, 1.0);
    final geoW = math.max((maxLng - minLng) * cosLat, 0.0001);
    final geoH = math.max(maxLat - minLat, 0.0001);
    final pad = strokeWidth * 2.2;
    final availW = math.max(size.width - pad * 2, 1.0);
    final availH = math.max(size.height - pad * 2, 1.0);
    final scale = math.min(availW / geoW, availH / geoH);
    final drawnW = geoW * scale;
    final drawnH = geoH * scale;
    final offsetX = (size.width - drawnW) / 2;
    final offsetY = (size.height - drawnH) / 2;

    Offset mapPoint(TrackPoint p) {
      final x = offsetX + (p.lng - minLng) * cosLat * scale;
      final y = offsetY + drawnH - (p.lat - minLat) * scale;
      return Offset(x, y);
    }

    if (points.length == 1) {
      canvas.drawCircle(mapPoint(points.first), strokeWidth, Paint()..color = color);
      return;
    }
    final path = Path()..moveTo(mapPoint(points.first).dx, mapPoint(points.first).dy);
    for (final p in points.skip(1)) {
      final o = mapPoint(p);
      path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    if (showMarkers) {
      canvas.drawCircle(
        mapPoint(points.first),
        strokeWidth * 0.95,
        Paint()..color = AppColors.forest,
      );
      canvas.drawCircle(
        mapPoint(points.last),
        strokeWidth * 0.95,
        Paint()..color = AppColors.signOrange,
      );
      canvas.drawCircle(
        mapPoint(points.last),
        strokeWidth * 0.42,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(RoutePainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.showMarkers != showMarkers;
}

/// Latar kotak-kotak untuk pratinjau transparansi.
class Checkerboard extends StatelessWidget {
  const Checkerboard({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CheckerboardPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _CheckerboardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cell = 18.0;
    final light = Paint()..color = const Color(0xFFF7F7F7);
    final dark = Paint()..color = const Color(0xFFD8D8D8);
    for (var y = 0.0; y < size.height; y += cell) {
      for (var x = 0.0; x < size.width; x += cell) {
        final even = ((x / cell).floor() + (y / cell).floor()).isEven;
        canvas.drawRect(
          Rect.fromLTWH(x, y, cell, cell),
          even ? light : dark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CheckerboardPainter oldDelegate) => false;
}
