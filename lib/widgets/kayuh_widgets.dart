import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/activity.dart';
import '../models/activity_mode.dart';
import '../theme/app_theme.dart';

/// Kartu putih bersih / senja dengan bayangan lembut, tanpa gradasi.
part 'kayuh_artwork.dart';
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

/// Dialog konfirmasi saat mengikuti atau batal mengikuti akun pengguna lain.
Future<bool> confirmFollowToggleDialog(
  BuildContext context, {
  required String userName,
  required bool currentlyFollowing,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(
        currentlyFollowing ? 'Batal mengikuti?' : 'Ikuti akun ini?',
      ),
      content: Text(
        currentlyFollowing
            ? 'Apakah kamu yakin ingin berhenti mengikuti $userName?'
            : 'Apakah kamu ingin mengikuti akun $userName?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(currentlyFollowing ? 'Tidak' : 'Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: currentlyFollowing
                ? Theme.of(ctx).colorScheme.error
                : AppColors.signOrange,
          ),
          child: Text(currentlyFollowing ? 'Batal Ikuti' : 'Ikuti'),
        ),
      ],
    ),
  );
  return ok == true;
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
