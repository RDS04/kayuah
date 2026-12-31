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

  IconData _iconFor(ActivityMode mode) => switch (mode) {
        ActivityMode.sepeda => Icons.directions_bike_rounded,
        ActivityMode.lari => Icons.directions_run_rounded,
        ActivityMode.jalan => Icons.directions_walk_rounded,
        ActivityMode.motor => Icons.two_wheeler_rounded,
        ActivityMode.mobil => Icons.directions_car_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final diamondSize = compact ? 38.0 : 44.0;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: compact ? 8 : 10),
      decoration: BoxDecoration(
        color: dark
            ? Colors.white.withValues(alpha: 0.03)
            : AppColors.pagi.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (final mode in ActivityMode.values)
            Expanded(
              child: _ModeTile(
                label: mode.label,
                icon: _iconFor(mode),
                isSelected: mode == selected,
                compact: compact,
                diamondSize: diamondSize,
                dark: dark,
                scheme: scheme,
                onTap: onChanged == null ? null : () => onChanged!(mode),
              ),
            ),
        ],
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.compact,
    required this.diamondSize,
    required this.dark,
    required this.scheme,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final bool compact;
  final double diamondSize;
  final bool dark;
  final ColorScheme scheme;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(compact ? 10 : 12);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: diamondSize + 16,
                height: diamondSize + 16,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    transform: Matrix4.translationValues(0, isSelected ? -2 : 0, 0),
                    child: Transform.rotate(
                      angle: math.pi / 4,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        width: diamondSize,
                        height: diamondSize,
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          gradient: isSelected
                              ? const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.signOrangeSoft,
                                    AppColors.signOrange,
                                  ],
                                )
                              : null,
                          color: isSelected
                              ? null
                              : (dark ? AppColors.senjaCard : Colors.white),
                          border: Border.all(
                            color: isSelected
                                ? Colors.white.withValues(alpha: 0.75)
                                : scheme.outlineVariant,
                            width: isSelected ? 1.5 : 1.1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppColors.signOrange
                                        .withValues(alpha: 0.32),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: dark ? 0.16 : 0.05,
                                    ),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                        ),
                        child: Transform.rotate(
                          angle: -math.pi / 4,
                          child: Icon(
                            icon,
                            size: compact ? 20 : 23,
                            color: isSelected
                                ? Colors.white
                                : scheme.onSurface.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 11 : 12,
                  fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                  color: isSelected
                      ? AppColors.signOrange
                      : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 3),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: isSelected ? 18 : 0,
                height: 2.5,
                decoration: BoxDecoration(
                  color: AppColors.signOrange,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
  final bool useRainbowGradient;
  final bool neonEnabled;

  const RoutePainter({
    required this.points,
    required this.color,
    this.strokeWidth = 6,
    this.showMarkers = true,
    this.useRainbowGradient = true,
    this.neonEnabled = true,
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
      final pt = mapPoint(points.first);
      canvas.drawCircle(pt, strokeWidth * 1.6, Paint()..color = color.withValues(alpha: 0.28));
      canvas.drawCircle(pt, strokeWidth, Paint()..color = color);
      return;
    }

    final mapped = points.map(mapPoint).toList();
    final path = Path()..moveTo(mapped.first.dx, mapped.first.dy);
    if (mapped.length == 2) {
      path.lineTo(mapped.last.dx, mapped.last.dy);
    } else {
      for (var i = 1; i < mapped.length - 1; i++) {
        final p1 = mapped[i];
        final p2 = mapped[i + 1];
        final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
        path.quadraticBezierTo(p1.dx, p1.dy, mid.dx, mid.dy);
      }
      path.lineTo(mapped.last.dx, mapped.last.dy);
    }

    final rect = Rect.fromLTWH(offsetX, offsetY, math.max(drawnW, 1), math.max(drawnH, 1));
    final neonShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        const Color(0xFF00F5D4),
        const Color(0xFF38BDF8),
        color,
        const Color(0xFFFFBE0B),
      ],
    ).createShader(rect);

    // 1. Halo neon luar lembut (hanya saat neon aktif)
    if (neonEnabled) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.26)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth * 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, strokeWidth * 0.9),
      );
    }
    // 2. Lapisan warna / gradasi rute utama
    final midPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = neonEnabled ? strokeWidth * 1.15 : strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (useRainbowGradient) {
      midPaint.shader = neonShader;
    } else {
      midPaint.color = color;
    }
    canvas.drawPath(path, midPaint);
    // 3. Filamen cahaya inti (hanya saat neon aktif)
    if (neonEnabled) {
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.0, strokeWidth * 0.34)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    if (showMarkers) {
      final start = mapped.first;
      final end = mapped.last;
      canvas.drawCircle(start, strokeWidth * 1.45, Paint()..color = const Color(0xFF00F5D4).withValues(alpha: 0.32));
      canvas.drawCircle(start, strokeWidth * 0.9, Paint()..color = const Color(0xFF00F5D4));
      canvas.drawCircle(end, strokeWidth * 1.55, Paint()..color = AppColors.signOrange.withValues(alpha: 0.34));
      canvas.drawCircle(end, strokeWidth * 0.95, Paint()..color = AppColors.signOrange);
      canvas.drawCircle(end, strokeWidth * 0.42, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(RoutePainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.showMarkers != showMarkers ||
      oldDelegate.useRainbowGradient != useRainbowGradient ||
      oldDelegate.neonEnabled != neonEnabled;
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
