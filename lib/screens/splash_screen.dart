// splash_screen.dart — Animasi loading Kayuah
// Urutan: tulisan KAYUAH tertidur -> digiling pesepeda sampai berdiri
// (huruf Y dan H oranye, selebihnya hitam) -> pesepeda burnout berasap
// lalu ngebut menghilang ke kanan -> tulisan memudar -> logo membesar
// dari tengah. Background putih dominan, gumpalan oranye tidak beraturan
// bergerak-gerak. Tanpa paket tambahan, cukup Flutter bawaan.
//
// Cara pakai:
//   MaterialApp(home: KayuahSplash(onFinished: () {
//     // pindah ke halaman utama di sini
//   }))

import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import '../widgets/kayuh_widgets.dart';

class KayuahSplash extends StatefulWidget {
  final VoidCallback? onFinished;
  const KayuahSplash({super.key, this.onFinished});

  @override
  State<KayuahSplash> createState() => _KayuahSplashState();
}

class _KayuahSplashState extends State<KayuahSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _notified = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..forward().whenComplete(_finish);
  }

  void _finish() {
    if (_notified) return;
    _notified = true;
    widget.onFinished?.call();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _c.value = 1;
          _finish();
        },
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(
            size: Size.infinite,
            painter: _SplashPainter(_c.value),
          ),
        ),
      ),
    );
  }
}

/// Alias kompatibilitas bila dipanggil sebagai `SplashScreen(onDone: ...)`.
class SplashScreen extends StatelessWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});

  @override
  Widget build(BuildContext context) => KayuahSplash(onFinished: onDone);
}

class _SplashPainter extends CustomPainter {
  final double p; // progres 0..1
  _SplashPainter(this.p);

  static const _orange = Color(0xFFD94F1E);
  static const _black = Color(0xFF171A17);
  static const _word = 'KAYUAH';

  double _seg(double a, double b) => ((p - a) / (b - a)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    _blob(canvas, center, size);
    _letters(canvas, center, size);
    _cyclist(canvas, center, size);
    _logo(canvas, center);
    _progress(canvas, size);
  }

  // Gumpalan oranye tidak beraturan, bergerak-gerak pelan.
  void _blob(Canvas canvas, Offset center, Size size) {
    for (var layer = 0; layer < 2; layer++) {
      final baseR = size.width * (layer == 0 ? 0.46 : 0.40);
      final path = Path();
      for (var i = 0; i <= 60; i++) {
        final a = i / 60 * math.pi * 2;
        final wobble = 1 +
            0.10 * math.sin(a * 3 + p * 6 + layer * 1.7) +
            0.06 * math.sin(a * 5 - p * 4 + layer);
        final r = baseR * wobble;
        final pt = center +
            Offset(math.cos(a) * r, math.sin(a) * r * 0.82) +
            Offset(layer * 14.0, layer * -10.0);
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()..color = _orange.withValues(alpha: layer == 0 ? 0.10 : 0.14),
      );
    }
  }

  // Posisi X tiap huruf + kapan huruf itu bangun (dilewati roda depan).
  List<double> _letterX(Size size) {
    final w = size.width * 0.78;
    final start = (size.width - w) / 2;
    return List.generate(6, (i) => start + w * (i + 0.5) / 6);
  }

  double _riderX(Size size) {
    final xs = _letterX(size);
    final ride = _seg(0.02, 0.55); // menggiling huruf
    final exit = _seg(0.55, 0.67); // ngebut keluar kanan
    final startX = xs.first - size.width * 0.30;
    final endX = xs.last + size.width * 0.06;
    if (exit <= 0) return startX + (endX - startX) * ride;
    final e = math.pow(exit, 2.35).toDouble(); // akselerasi ngebut
    return endX + (size.width * 0.75) * e;
  }

  void _letters(Canvas canvas, Offset center, Size size) {
    final fade = 1 - _seg(0.70, 0.78);
    if (fade <= 0) return;
    final xs = _letterX(size);
    final riderX = _riderX(size);
    final baseY = center.dy + size.height * 0.10;
    final fontSize = size.width * 0.155;

    for (var i = 0; i < _word.length; i++) {
      // Huruf bangun saat roda depan melewatinya.
      final awake = ((riderX - (xs[i] - fontSize * 0.4)) / (fontSize * 0.8))
          .clamp(0.0, 1.0);
      final isOrange = i == 2 || i == 5; // Y dan H
      final target = isOrange ? _orange : _black;
      final asleep = target.withValues(alpha: 0.28);
      final color =
          Color.lerp(asleep, target, awake)!.withValues(alpha: fade);

      final tp = TextPainter(
        text: TextSpan(
          text: _word[i],
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: color,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.save();
      canvas.translate(xs[i], baseY);
      // Tertidur: gepeng di tanah. Bangun: berdiri tegak.
      final squash = 0.14 + 0.86 * Curves.easeOutBack.transform(awake);
      canvas.scale(1, squash);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height));
      canvas.restore();

      if (awake < 0.1) {
        final zzz = TextPainter(
          text: TextSpan(
            text: 'z',
            style: TextStyle(
              fontSize: fontSize * 0.28,
              color: _orange.withValues(alpha: 0.55 * fade),
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        zzz.paint(
          canvas,
          Offset(xs[i] + fontSize * 0.25, baseY - fontSize * 0.35),
        );
      }
    }
  }

  void _cyclist(Canvas canvas, Offset center, Size size) {
    final exit = _seg(0.55, 0.67);
    if (exit >= 1) return;
    final x = _riderX(size);
    final groundY = center.dy + size.height * 0.10;
    final r = size.width * 0.055; // jari-jari roda
    final rear = Offset(x - r * 1.9, groundY - r);
    final front = Offset(x + r * 0.4, groundY - r);
    final spin = p * 40 + exit * 30;

    _smoke(canvas, rear, groundY, size);

    final tyre = Paint()
      ..color = _black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    final spoke = Paint()
      ..color = _black.withValues(alpha: 0.45)
      ..strokeWidth = 1.6;
    for (final hub in [rear, front]) {
      canvas.drawCircle(hub, r, tyre);
      for (var s = 0; s < 6; s++) {
        final a = spin + s * math.pi / 3;
        canvas.drawLine(
          hub,
          hub + Offset(math.cos(a) * r, math.sin(a) * r),
          spoke,
        );
      }
    }

    // Rangka sepeda
    final frame = Paint()
      ..color = _orange
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final seat = Offset(x - r * 1.15, groundY - r * 2.15);
    final crank = Offset(x - r * 0.75, groundY - r * 0.95);
    final bar = Offset(x + r * 0.25, groundY - r * 2.25);
    canvas.drawLine(rear, seat, frame);
    canvas.drawLine(seat, bar, frame);
    canvas.drawLine(bar, front, frame);
    canvas.drawLine(crank, seat, frame);
    canvas.drawLine(crank, bar, frame);
    canvas.drawLine(rear, crank, frame);

    // Pengendara: helm, badan, lengan, kaki mengayuh
    final hip = seat + const Offset(0, -6);
    final shoulder = Offset(x - r * 0.15, groundY - r * 3.15);
    final body = Paint()
      ..color = _black
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(hip, shoulder, body); // torso
    canvas.drawLine(shoulder, bar, body..strokeWidth = 5); // lengan
    for (var leg = 0; leg < 2; leg++) {
      final a = spin * 0.9 + leg * math.pi;
      final foot = crank + Offset(math.cos(a) * r * 0.55, math.sin(a) * r * 0.55);
      final knee = Offset(
        (hip.dx + foot.dx) / 2 + r * 0.35,
        (hip.dy + foot.dy) / 2 - r * 0.15,
      );
      final legPaint = Paint()
        ..color = _black.withValues(alpha: leg == 0 ? 1 : 0.55)
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(hip, knee, legPaint);
      canvas.drawLine(knee, foot, legPaint);
    }
    // Kepala + helm oranye
    final head = shoulder + Offset(r * 0.28, -r * 0.42);
    canvas.drawCircle(head, r * 0.42, Paint()..color = const Color(0xFFF2C49B));
    canvas.drawArc(
      Rect.fromCircle(center: head, radius: r * 0.46),
      math.pi,
      math.pi,
      true,
      Paint()..color = _orange,
    );

    // Garis kecepatan saat ngebut
    if (exit > 0) {
      final speed = Paint()
        ..color = _orange.withValues(alpha: 0.7 * (1 - exit))
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 3; i++) {
        final y = groundY - r * (0.7 + i * 0.8);
        canvas.drawLine(
          Offset(rear.dx - r * 2.6, y),
          Offset(rear.dx - r * 1.2, y),
          speed,
        );
      }
    }
  }

  // Asap ban belakang saat burnout sebelum ngebut.
  void _smoke(Canvas canvas, Offset rear, double groundY, Size size) {
    final burn = _seg(0.52, 0.67);
    if (burn <= 0) return;
    for (var i = 0; i < 16; i++) {
      final t = (burn * 1.4 - i / 16).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final pos = Offset(
        rear.dx - t * size.width * 0.16 - (i % 4) * 6,
        groundY - t * size.height * 0.05 - (i % 3) * 7,
      );
      canvas.drawCircle(
        pos,
        5 + t * 20,
        Paint()..color = Colors.grey.withValues(alpha: 0.30 * (1 - t)),
      );
    }
  }

  // Logo belah ketupat Kayuh membesar dari tengah (konsisten dengan KayuhLogo).
  void _logo(Canvas canvas, Offset center) {
    final t = Curves.easeOutBack.transform(_seg(0.77, 0.92));
    if (t <= 0) return;
    final halfH = 56.0 * t;
    final halfW = halfH * 0.88;

    Path diamond(double w, double h) => Path()
      ..moveTo(center.dx, center.dy - h)
      ..lineTo(center.dx + w, center.dy)
      ..lineTo(center.dx, center.dy + h)
      ..lineTo(center.dx - w, center.dy)
      ..close();

    canvas.drawPath(diamond(halfW, halfH), Paint()..color = _orange);

    final inset = 6.0 * t;
    canvas.drawPath(
      diamond(halfW - inset, halfH - inset),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * t,
    );

    final bikeW = halfW * 1.10;
    final bikeH = bikeW * 0.56;
    drawBicycle(
      canvas,
      Rect.fromCenter(center: center, width: bikeW, height: bikeH),
      color: Colors.white,
      frameColor: Colors.white,
      strokeWidth: 2.6 * t,
    );
  }

  void _progress(Canvas canvas, Size size) {
    final w = size.width * 0.42;
    final rect = Rect.fromLTWH((size.width - w) / 2, size.height * 0.86, w, 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(2)),
      Paint()..color = _orange.withValues(alpha: 0.18),
    );
    final fill = Rect.fromLTWH(rect.left, rect.top, w * p, 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(fill, const Radius.circular(2)),
      Paint()..color = _orange,
    );
  }

  @override
  bool shouldRepaint(_SplashPainter old) => old.p != p;
}
