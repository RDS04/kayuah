import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/activity.dart';
import '../models/activity_mode.dart';
import '../theme/app_theme.dart';

/// Kartu putih bersih / senja dengan bayangan lembut, tanpa gradasi.
class KayuhCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;

  const KayuhCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: scheme.outline,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.28 : 0.08),
            blurRadius: 4,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const SectionTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Latar bersih dan tenang untuk setiap layar Kayuh.
class KayuhBackground extends StatelessWidget {
  final Widget child;
  final int seed;

  const KayuhBackground({
    super.key,
    required this.child,
    this.seed = 0,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? AppColors.senja : const Color(0xFFF6F7F4),
      child: child,
    );
  }
}

/// Menggambar sepeda garis sederhana di dalam [rect].
void drawBicycle(
  Canvas canvas,
  Rect rect, {
  required Color color,
  Color? frameColor,
  double strokeWidth = 3,
}) {
  final wheelRadius = rect.height * 0.34;
  final leftWheel = Offset(
    rect.left + wheelRadius + rect.width * 0.04,
    rect.bottom - wheelRadius,
  );
  final rightWheel = Offset(
    rect.right - wheelRadius - rect.width * 0.04,
    rect.bottom - wheelRadius,
  );
  final seat = Offset(rect.left + rect.width * 0.38, rect.top + rect.height * 0.18);
  final handle = Offset(rect.left + rect.width * 0.74, rect.top + rect.height * 0.16);
  final crank = Offset(rect.left + rect.width * 0.50, rect.bottom - wheelRadius * 0.92);

  final wheelPaint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round;
  canvas.drawCircle(leftWheel, wheelRadius, wheelPaint);
  canvas.drawCircle(rightWheel, wheelRadius, wheelPaint);

  final spokePaint = Paint()
    ..color = color.withValues(alpha: 0.55)
    ..strokeWidth = math.max(1, strokeWidth * 0.45);
  for (final center in [leftWheel, rightWheel]) {
    for (var i = 0; i < 6; i++) {
      final angle = i * math.pi / 3;
      canvas.drawLine(
        center,
        center + Offset(math.cos(angle), math.sin(angle)) * wheelRadius,
        spokePaint,
      );
    }
  }

  final framePaint = Paint()
    ..color = frameColor ?? color
    ..style = PaintingStyle.stroke
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final frame = Path()
    ..moveTo(leftWheel.dx, leftWheel.dy)
    ..lineTo(seat.dx, seat.dy)
    ..lineTo(handle.dx, handle.dy)
    ..lineTo(crank.dx, crank.dy)
    ..close()
    ..moveTo(seat.dx, seat.dy)
    ..lineTo(crank.dx, crank.dy)
    ..moveTo(handle.dx, handle.dy)
    ..lineTo(rightWheel.dx, rightWheel.dy);
  canvas.drawPath(frame, framePaint);
  canvas.drawLine(
    seat + Offset(-rect.width * 0.055, -2),
    seat + Offset(rect.width * 0.045, -2),
    framePaint,
  );
  canvas.drawLine(
    handle + Offset(-rect.width * 0.015, -rect.height * 0.08),
    handle + Offset(rect.width * 0.055, -rect.height * 0.04),
    framePaint,
  );
  canvas.drawCircle(crank, strokeWidth * 1.15, Paint()..color = frameColor ?? color);
}

/// Logo belah ketupat memanjang seperti rambu jalan.
class KayuhLogo extends StatelessWidget {
  final double size;
  final Color? signColor;
  final Color? pictogramColor;

  const KayuhLogo({
    super.key,
    this.size = 42,
    this.signColor,
    this.pictogramColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 0.8,
      height: size,
      child: CustomPaint(
        painter: _LogoPainter(
          signColor: signColor ?? AppColors.signOrange,
          pictogramColor: pictogramColor ?? Colors.white,
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  final Color signColor;
  final Color pictogramColor;

  const _LogoPainter({required this.signColor, required this.pictogramColor});

  @override
  void paint(Canvas canvas, Size size) {
    final sign = Path()
      ..moveTo(size.width / 2, 1)
      ..lineTo(size.width - 1, size.height / 2)
      ..lineTo(size.width / 2, size.height - 1)
      ..lineTo(1, size.height / 2)
      ..close();
    canvas.drawPath(sign, Paint()..color = signColor);

    final inner = Path()
      ..moveTo(size.width / 2, size.height * 0.10)
      ..lineTo(size.width * 0.90, size.height / 2)
      ..lineTo(size.width / 2, size.height * 0.90)
      ..lineTo(size.width * 0.10, size.height / 2)
      ..close();
    canvas.drawPath(
      inner,
      Paint()
        ..color = pictogramColor.withValues(alpha: 0.82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, size.width * 0.035),
    );

    drawBicycle(
      canvas,
      Rect.fromLTWH(
        size.width * 0.20,
        size.height * 0.34,
        size.width * 0.60,
        size.height * 0.32,
      ),
      color: pictogramColor,
      frameColor: pictogramColor,
      strokeWidth: math.max(1.4, size.width * 0.045),
    );
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) =>
      oldDelegate.signColor != signColor ||
      oldDelegate.pictogramColor != pictogramColor;
}

/// Piktogram mode gaya rambu jalan, digambar khusus (bukan emoji).
class ModePictogram extends StatelessWidget {
  final ActivityMode mode;
  final Color color;
  final double size;

  const ModePictogram({
    super.key,
    required this.mode,
    required this.color,
    this.size = 34,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ModePictogramPainter(mode, color)),
    );
  }
}

class _ModePictogramPainter extends CustomPainter {
  final ActivityMode mode;
  final Color color;

  const _ModePictogramPainter(this.mode, this.color);

  Paint get _paint => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.2
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 48;
    canvas.scale(s, s);
    switch (mode) {
      case ActivityMode.sepeda:
        drawBicycle(
          canvas,
          const Rect.fromLTWH(3, 12, 42, 27),
          color: color,
          frameColor: color,
          strokeWidth: 3,
        );
      case ActivityMode.lari:
        _person(canvas, running: true);
        canvas.drawLine(const Offset(3, 18), const Offset(13, 18), _paint);
        canvas.drawLine(const Offset(1, 25), const Offset(11, 25), _paint);
      case ActivityMode.jalan:
        _person(canvas, running: false);
        for (var x = 5.0; x < 44; x += 9) {
          canvas.drawLine(Offset(x, 43), Offset(x + 5, 43), _paint);
        }
      case ActivityMode.motor:
        _motor(canvas);
      case ActivityMode.mobil:
        _car(canvas);
    }
  }

  void _person(Canvas canvas, {required bool running}) {
    final head = running ? const Offset(31, 8) : const Offset(27, 7);
    canvas.drawCircle(head, 4.4, Paint()..color = color);
    final hip = running ? const Offset(25, 23) : const Offset(24, 23);
    final shoulder = running ? const Offset(29, 14) : const Offset(26, 14);
    canvas.drawLine(shoulder, hip, _paint);
    if (running) {
      canvas.drawLine(shoulder, const Offset(20, 20), _paint);
      canvas.drawLine(const Offset(20, 20), const Offset(25, 26), _paint);
      canvas.drawLine(shoulder, const Offset(37, 19), _paint);
      canvas.drawLine(hip, const Offset(35, 30), _paint);
      canvas.drawLine(const Offset(35, 30), const Offset(43, 29), _paint);
      canvas.drawLine(hip, const Offset(16, 31), _paint);
      canvas.drawLine(const Offset(16, 31), const Offset(12, 41), _paint);
    } else {
      canvas.drawLine(shoulder, const Offset(18, 25), _paint);
      canvas.drawLine(shoulder, const Offset(34, 24), _paint);
      canvas.drawLine(hip, const Offset(18, 34), _paint);
      canvas.drawLine(const Offset(18, 34), const Offset(17, 42), _paint);
      canvas.drawLine(hip, const Offset(32, 33), _paint);
      canvas.drawLine(const Offset(32, 33), const Offset(36, 41), _paint);
    }
  }

  void _motor(Canvas canvas) {
    canvas.drawCircle(const Offset(11, 36), 7, _paint);
    canvas.drawCircle(const Offset(38, 36), 7, _paint);
    final body = Path()
      ..moveTo(11, 36)
      ..lineTo(20, 25)
      ..lineTo(29, 25)
      ..lineTo(34, 18)
      ..lineTo(38, 36)
      ..moveTo(20, 25)
      ..lineTo(25, 36)
      ..lineTo(38, 36)
      ..moveTo(15, 20)
      ..lineTo(24, 20)
      ..lineTo(29, 25);
    canvas.drawPath(body, _paint);
    canvas.drawLine(const Offset(34, 18), const Offset(39, 14), _paint);
  }

  void _car(Canvas canvas) {
    final body = Path()
      ..moveTo(5, 34)
      ..lineTo(7, 25)
      ..lineTo(15, 23)
      ..lineTo(20, 14)
      ..lineTo(33, 14)
      ..lineTo(39, 23)
      ..lineTo(44, 26)
      ..lineTo(44, 34)
      ..lineTo(38, 34)
      ..moveTo(17, 34)
      ..lineTo(5, 34)
      ..moveTo(20, 14)
      ..lineTo(21, 23)
      ..lineTo(38, 23)
      ..moveTo(27, 14)
      ..lineTo(27, 23);
    canvas.drawPath(body, _paint);
    canvas.drawCircle(const Offset(14, 35), 4.5, _paint);
    canvas.drawCircle(const Offset(35, 35), 4.5, _paint);
  }

  @override
  bool shouldRepaint(_ModePictogramPainter oldDelegate) =>
      oldDelegate.mode != mode || oldDelegate.color != color;
}

class DiamondClipper extends CustomClipper<Path> {
  const DiamondClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width / 2, 0)
    ..lineTo(size.width, size.height / 2)
    ..lineTo(size.width / 2, size.height)
    ..lineTo(0, size.height / 2)
    ..close();

  @override
  bool shouldReclip(DiamondClipper oldClipper) => false;
}

/// Pilihan lima mode berbentuk tanda belah ketupat.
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
    final latRange = math.max(maxLat - minLat, 0.0001);
    final lngRange = math.max(maxLng - minLng, 0.0001);
    final pad = strokeWidth * 2.2;
    Offset mapPoint(TrackPoint p) {
      final x = pad + (p.lng - minLng) / lngRange * (size.width - pad * 2);
      final y = size.height -
          pad -
          (p.lat - minLat) / latRange * (size.height - pad * 2);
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
