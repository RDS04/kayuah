part of 'animasi_target_tercapai.dart';

/// Pelukis piala emas 3D dengan kilauan cahaya bergerak.
class _TrophyAssetPainter extends CustomPainter {
  const _TrophyAssetPainter({required this.kilau});
  final double kilau;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final goldGrad = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFF3B0), Color(0xFFF2B705), Color(0xFFB4690E)],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    final handlePaint = Paint()
      ..color = const Color(0xFFF2B705)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.08
      ..strokeCap = StrokeCap.round;

    final leftHandle = Path()
      ..moveTo(w * 0.27, h * 0.18)
      ..cubicTo(w * 0.04, h * 0.16, w * 0.06, h * 0.48, w * 0.30, h * 0.46);
    final rightHandle = Path()
      ..moveTo(w * 0.73, h * 0.18)
      ..cubicTo(w * 0.96, h * 0.16, w * 0.94, h * 0.48, w * 0.70, h * 0.46);
    canvas.drawPath(leftHandle, handlePaint);
    canvas.drawPath(rightHandle, handlePaint);

    // Mangkuk piala.
    final cup = Path()
      ..moveTo(w * 0.24, h * 0.10)
      ..lineTo(w * 0.76, h * 0.10)
      ..cubicTo(w * 0.76, h * 0.48, w * 0.62, h * 0.58, w * 0.50, h * 0.62)
      ..cubicTo(w * 0.38, h * 0.58, w * 0.24, h * 0.48, w * 0.24, h * 0.10)
      ..close();
    canvas.drawPath(cup, Paint()..shader = goldGrad);

    // Kilau diagonal pada mangkuk.
    canvas.save();
    canvas.clipPath(cup);
    final sx = -w * 0.3 + kilau * w * 1.6;
    canvas.drawPolygon(
      [Offset(sx, 0), Offset(sx + w * 0.18, 0), Offset(sx - w * 0.12, h), Offset(sx - w * 0.30, h)],
      Paint()..color = Colors.white.withValues(alpha: 0.38),
    );
    canvas.restore();

    // Batang & alas piala.
    canvas.drawRect(Rect.fromLTWH(w * 0.44, h * 0.60, w * 0.12, h * 0.16), Paint()..shader = goldGrad);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.30, h * 0.75, w * 0.40, h * 0.10), const Radius.circular(4)),
      Paint()..color = const Color(0xFFD97706),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.22, h * 0.84, w * 0.56, h * 0.12), const Radius.circular(5)),
      Paint()..color = const Color(0xFF3E2723),
    );

    // Bintang tengah piala.
    _drawStar(canvas, Offset(w * 0.50, h * 0.31), w * 0.11, const Color(0xFFD94F1E));
  }

  @override
  bool shouldRepaint(_TrophyAssetPainter oldDelegate) => oldDelegate.kilau != kilau;
}

/// Pelukis medali berpita dengan efek metalik.
class _MedalAssetPainter extends CustomPainter {
  const _MedalAssetPainter({required this.ribbonColor, required this.isCheck});
  final Color ribbonColor;
  final bool isCheck;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Pita V atas.
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.24, 0)
        ..lineTo(w * 0.44, 0)
        ..lineTo(w * 0.52, h * 0.44)
        ..lineTo(w * 0.38, h * 0.44)
        ..close(),
      Paint()..color = ribbonColor,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.76, 0)
        ..lineTo(w * 0.56, 0)
        ..lineTo(w * 0.48, h * 0.44)
        ..lineTo(w * 0.62, h * 0.44)
        ..close(),
      Paint()..color = ribbonColor.withValues(alpha: 0.78),
    );

    // Cakram medali emas.
    final center = Offset(w * 0.50, h * 0.66);
    final radius = w * 0.34;
    final discRect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF3B0), Color(0xFFF2B705), Color(0xFFB4690E)],
        ).createShader(discRect),
    );
    canvas.drawCircle(
      center,
      radius * 0.80,
      Paint()
        ..color = const Color(0xFFD97706)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    if (isCheck) {
      final check = Path()
        ..moveTo(center.dx - radius * 0.34, center.dy + radius * 0.02)
        ..lineTo(center.dx - radius * 0.08, center.dy + radius * 0.30)
        ..lineTo(center.dx + radius * 0.38, center.dy - radius * 0.26);
      canvas.drawPath(
        check,
        Paint()
          ..color = const Color(0xFF991B1B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    } else {
      _drawStar(canvas, center, radius * 0.44, const Color(0xFFD94F1E));
    }
  }

  @override
  bool shouldRepaint(_MedalAssetPainter oldDelegate) => false;
}

/// Cincin api bersegmen yang berputar di sekeliling lencana.
class _CincinApiPainter extends CustomPainter {
  const _CincinApiPainter({required this.putar, required this.denyut});
  final double putar;
  final double denyut;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.45;
    const segments = 16;
    const colors = [
      KayuahAnimasiTarget.oranye,
      KayuahAnimasiTarget.kuning,
      Color(0xFFFF7A3D),
      Color(0xFFFFD166),
    ];

    for (var i = 0; i < segments; i++) {
      final start = putar + i * (math.pi * 2 / segments);
      const sweep = (math.pi * 2 / segments) * 0.62;
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: 0.70 + denyut * 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6 + (i.isEven ? 3 : 0)
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_CincinApiPainter oldDelegate) =>
      oldDelegate.putar != putar || oldDelegate.denyut != denyut;
}

void _drawStar(Canvas canvas, Offset center, double radius, Color color) {
  final path = Path();
  for (var i = 0; i < 10; i++) {
    final r = i.isEven ? radius : radius * 0.44;
    final angle = -math.pi / 2 + i * math.pi / 5;
    final pt = Offset(center.dx + math.cos(angle) * r, center.dy + math.sin(angle) * r);
    if (i == 0) {
      path.moveTo(pt.dx, pt.dy);
    } else {
      path.lineTo(pt.dx, pt.dy);
    }
  }
  path.close();
  canvas.drawPath(path, Paint()..color = color);
}

extension on Canvas {
  void drawPolygon(List<Offset> pts, Paint paint) {
    if (pts.isEmpty) return;
    final path = Path()..addPolygon(pts, true);
    drawPath(path, paint);
  }
}

class _BannerSederhana extends StatelessWidget {
  const _BannerSederhana({required this.kalori, required this.target});
  final int kalori;
  final int target;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: KayuahAnimasiTarget.aspal.withValues(alpha: 0.92),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events, color: KayuahAnimasiTarget.kuning, size: 56),
              const SizedBox(height: 16),
              const Text(
                'Target kalori hari ini tercapai',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text('$kalori dari $target kkal', style: const TextStyle(color: Colors.white70, fontSize: 16)),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: KayuahAnimasiTarget.oranye,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(side: BorderSide(color: KayuahAnimasiTarget.kuning, width: 2)),
                ),
                child: const Text('Mantap!'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
