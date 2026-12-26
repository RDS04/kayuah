part of 'splash_screen.dart';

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

    // Garis lantai oranye di bawah tulisan KAYUAH
    canvas.drawLine(
      Offset(xs.first - fontSize * 0.45, baseY + 8),
      Offset(xs.last + fontSize * 0.45, baseY + 8),
      Paint()
        ..color = _orange.withValues(alpha: fade)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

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
    final r = size.width * 0.064; // jari-jari roda
    final rear = Offset(x - r * 2.1, groundY - r);
    final front = Offset(x + r * 0.5, groundY - r);
    final spin = p * 38 + exit * 28;
    const skin = Color(0xFFA86E44);

    _smoke(canvas, rear, groundY, size);

    // Roda balap: ban hitam, velg abu terang, jari-jari, dan reflektor oranye
    final tyre = Paint()
      ..color = _black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2;
    final rim = Paint()
      ..color = const Color(0xFFE6E6E6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final spoke = Paint()
      ..color = _black.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    for (final hub in [rear, front]) {
      canvas.drawCircle(hub, r, tyre);
      canvas.drawCircle(hub, r - 2.4, rim);
      for (var s = 0; s < 8; s++) {
        final a = spin + s * math.pi / 4;
        canvas.drawLine(
          hub,
          hub + Offset(math.cos(a) * (r - 2), math.sin(a) * (r - 2)),
          spoke,
        );
      }
      // Reflektor oranye kecil berputar di velg
      final refAngle = spin + 0.6;
      canvas.drawCircle(
        hub + Offset(math.cos(refAngle) * (r * 0.66), math.sin(refAngle) * (r * 0.66)),
        2.6,
        Paint()..color = _orange,
      );
      canvas.drawCircle(hub, 2.8, Paint()..color = Colors.white);
    }

    // Rangka road bike oranye + rantai + gir putih
    final seat = Offset(x - r * 1.25, groundY - r * 2.05);
    final crank = Offset(x - r * 0.85, groundY - r * 0.95);
    final headTube = Offset(x + r * 0.12, groundY - r * 2.05);

    // Rantai sepeda
    canvas.drawLine(
      rear + const Offset(0, 2),
      crank + const Offset(0, 4),
      Paint()
        ..color = Colors.grey.shade600
        ..strokeWidth = 1.6,
    );

    final frame = Paint()
      ..color = _orange
      ..strokeWidth = 3.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawLine(rear, seat, frame);
    canvas.drawLine(seat, headTube, frame);
    canvas.drawLine(headTube, front, frame);
    canvas.drawLine(crank, seat, frame);
    canvas.drawLine(crank, headTube, frame);
    canvas.drawLine(rear, crank, frame);

    // Gir putih dengan titik oranye di tengah
    canvas.drawCircle(crank, r * 0.28, Paint()..color = Colors.white);
    canvas.drawCircle(
      crank,
      r * 0.28,
      Paint()
        ..color = Colors.grey.shade400
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(crank, 2.4, Paint()..color = _orange);

    // Setang lengkung (dropbar) hitam
    final dropBar = headTube + Offset(r * 0.18, -r * 0.22);
    canvas.drawLine(headTube, dropBar, frame..strokeWidth = 3);
    canvas.drawArc(
      Rect.fromCircle(center: dropBar + Offset(r * 0.05, r * 0.18), radius: r * 0.24),
      -math.pi * 0.55,
      math.pi * 1.15,
      false,
      Paint()
        ..color = _black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round,
    );

    // Kaki belakang (lebih gelap)
    void drawLeg(int legIndex, Color legSkinColor) {
      final a = spin * 0.9 + legIndex * math.pi;
      final foot = crank + Offset(math.cos(a) * r * 0.52, math.sin(a) * r * 0.52);
      final hipPos = seat + Offset(-r * 0.15, -r * 0.22);
      final knee = Offset(
        (hipPos.dx + foot.dx) / 2 + r * 0.36,
        (hipPos.dy + foot.dy) / 2 - r * 0.18,
      );
      // Paha (celana pendek hitam)
      canvas.drawLine(
        hipPos,
        knee,
        Paint()
          ..color = _black
          ..strokeWidth = r * 0.42
          ..strokeCap = StrokeCap.round,
      );
      // Betis (warna kulit)
      canvas.drawLine(
        knee,
        foot,
        Paint()
          ..color = legSkinColor
          ..strokeWidth = r * 0.26
          ..strokeCap = StrokeCap.round,
      );
      // Sepatu hitam
      canvas.drawLine(
        foot + Offset(-r * 0.10, 0),
        foot + Offset(r * 0.22, r * 0.04),
        Paint()
          ..color = _black
          ..strokeWidth = r * 0.22
          ..strokeCap = StrokeCap.round,
      );
    }

    drawLeg(1, const Color(0xFF8A5835));

    // Celana & sadel hitam
    final hip = seat + Offset(-r * 0.18, -r * 0.26);
    canvas.drawCircle(hip, r * 0.38, Paint()..color = _black);

    // Jersey oranye miring ke depan + garis putih
    final shoulder = Offset(x - r * 0.08, groundY - r * 3.10);
    canvas.drawLine(
      hip,
      shoulder,
      Paint()
        ..color = _orange
        ..strokeWidth = r * 0.72
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      hip + Offset(r * 0.04, -r * 0.12),
      shoulder + Offset(-r * 0.10, -r * 0.02),
      Paint()
        ..color = Colors.white
        ..strokeWidth = r * 0.13
        ..strokeCap = StrokeCap.round,
    );

    // Kaki depan (di atas celana & di depan rangka)
    drawLeg(0, skin);

    // Lengan mengarah ke dropbar
    final elbow = Offset(
      (shoulder.dx + dropBar.dx) / 2 - r * 0.05,
      (shoulder.dy + dropBar.dy) / 2 + r * 0.12,
    );
    final armPaint = Paint()
      ..color = skin
      ..strokeWidth = r * 0.24
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(shoulder, elbow, armPaint);
    canvas.drawLine(elbow, dropBar + Offset(r * 0.14, 0), armPaint);
    // Lengan baju oranye
    canvas.drawLine(
      shoulder,
      Offset.lerp(shoulder, elbow, 0.55)!,
      Paint()
        ..color = _orange
        ..strokeWidth = r * 0.34
        ..strokeCap = StrokeCap.round,
    );

    // Kepala + kacamata hitam + helm balap oranye
    final head = shoulder + Offset(r * 0.34, -r * 0.34);
    canvas.drawCircle(head, r * 0.36, Paint()..color = skin);
    // Kacamata balap hitam
    canvas.drawLine(
      head + Offset(r * 0.08, -r * 0.04),
      head + Offset(r * 0.38, -r * 0.02),
      Paint()
        ..color = _black
        ..strokeWidth = r * 0.14
        ..strokeCap = StrokeCap.round,
    );
    // Helm oranye aerodinamis
    canvas.drawArc(
      Rect.fromCircle(center: head + Offset(-r * 0.04, -r * 0.04), radius: r * 0.44),
      math.pi * 0.92,
      math.pi * 1.12,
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
    final pct = (p * 100).clamp(0, 100).round();
    final tp = TextPainter(
      text: TextSpan(
        text: '$pct%',
        style: const TextStyle(
          color: _black,
          fontSize: 13,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((size.width - tp.width) / 2, rect.bottom + 10));
  }

  @override
  bool shouldRepaint(_SplashPainter old) => old.p != p;
}
