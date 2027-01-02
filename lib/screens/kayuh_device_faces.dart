part of 'kayuh_device_screen.dart';

extension _AlatPainterFaces on _AlatPainter {
  void _gambarDepan(
    Canvas canvas,
    _Proyeksi Function(_V3) proyeksi,
  ) {
    const double z = _AlatPainter._tebal + 0.002;
    _bintik(canvas, proyeksi, z, true);

    Offset titik(double x, double y) => proyeksi(_V3(x, y, z)).titik;
    final double skala = proyeksi(const _V3(0, 0, z)).skala;

    // Bingkai kaca gelap di sekeliling layar.
    final bezelPts = _roundedProfile(0.65, 1.40, -0.80, 0.13, cornerSteps: 6);
    final Path bezel = Path()
      ..addPolygon([for (final p in bezelPts) titik(p.x, p.y)], true);
    canvas.drawPath(bezel, Paint()..color = const Color(0xFF15181E));

    // Layar perangkat dengan sudut membulat.
    final screenPts = _roundedProfile(0.60, 1.34, -0.74, 0.10, cornerSteps: 6);
    final Path layar = Path()
      ..addPolygon(
        [for (final p in screenPts) titik(p.x, p.y)],
        true,
      );
    final Color screenBg = !isConnected
        ? const Color(0xFF0E141B)
        : (connectPulse < 1.0
            ? const Color(0xFF0D2319)
            : const Color(0xFF103456));
    canvas.drawPath(layar, Paint()..color = screenBg);
    canvas.save();
    canvas.clipPath(layar);

    if (!isConnected) {
      _gambarLayarTerputus(canvas, proyeksi, z);
    } else if (connectPulse < 1.0) {
      _gambarLayarReady(canvas, proyeksi, z);
    } else {
      _gambarLayarPeta(canvas, proyeksi, titik, skala, z);
    }
    // Kilau kaca diagonal halus di sudut kiri atas layar.
    final Path kilauKaca = Path()
      ..moveTo(titik(-0.60, 1.34).dx, titik(-0.60, 1.34).dy)
      ..lineTo(titik(0.18, 1.34).dx, titik(0.18, 1.34).dy)
      ..lineTo(titik(-0.60, 0.25).dx, titik(-0.60, 0.25).dy)
      ..close();
    canvas.drawPath(
      kilauKaca,
      Paint()..color = Colors.white.withValues(alpha: 0.05),
    );
    canvas.restore();

    canvas.drawPath(
      layar,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // LED status di bingkai atas.
    final _Proyeksi led = proyeksi(const _V3(0.68, 1.52, z));
    canvas.drawCircle(
      led.titik,
      math.max(2.5, skala * 0.035),
      Paint()..color = warnaLed,
    );
  }

  void _gambarLayarTerputus(
    Canvas canvas,
    _Proyeksi Function(_V3) proyeksi,
    double z,
  ) {
    final Color ikonWarna = isSearching ? _cyan : const Color(0xFFFF7A45);
    _transformPlane(canvas, proyeksi, 0, 0.42, z, () {
      canvas.drawCircle(
        Offset.zero,
        0.30,
        Paint()..color = ikonWarna.withValues(alpha: 0.15),
      );
      canvas.drawCircle(
        Offset.zero,
        0.30,
        Paint()
          ..color = ikonWarna.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.025,
      );
      // Simbol Bluetooth klasik di tengah lingkaran.
      final Path bt = Path()
        ..moveTo(-0.08, -0.09)
        ..lineTo(0.09, 0.08)
        ..lineTo(0.0, 0.17)
        ..lineTo(0.0, -0.17)
        ..lineTo(0.09, -0.08)
        ..lineTo(-0.08, 0.09);
      canvas.drawPath(
        bt,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.032
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      if (!isSearching) {
        // Garis silang tanda Bluetooth belum terhubung.
        canvas.drawLine(
          const Offset(-0.20, -0.20),
          const Offset(0.20, 0.20),
          Paint()
            ..color = ikonWarna
            ..strokeWidth = 0.036
            ..strokeCap = StrokeCap.round,
        );
      }
    });
    _teks3D(canvas, proyeksi, isSearching ? 'MENCARI...' : 'TERPUTUS', 0, -0.06,
        z, 0.13, Colors.white, FontWeight.w800);
    _teks3D(canvas, proyeksi,
        isSearching ? 'Bluetooth BLE' : 'BT Tidak Terhubung', 0, -0.25, z, 0.085,
        Colors.white.withValues(alpha: 0.65), FontWeight.w600);
  }

  void _gambarLayarReady(
    Canvas canvas,
    _Proyeksi Function(_V3) proyeksi,
    double z,
  ) {
    final t = connectPulse.clamp(0.0, 1.0);
    _transformPlane(canvas, proyeksi, 0, 0.44, z, () {
      canvas.drawCircle(
        Offset.zero,
        0.22 + t * 0.16,
        Paint()
          ..color = _hijau.withValues(alpha: (1 - t) * 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.03,
      );
      canvas.drawCircle(
        Offset.zero,
        0.26,
        Paint()..color = _hijau.withValues(alpha: 0.22),
      );
      final Path check = Path()
        ..moveTo(-0.11, 0.01)
        ..lineTo(-0.02, 0.10)
        ..lineTo(0.13, -0.09);
      canvas.drawPath(
        check,
        Paint()
          ..color = _hijau
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.045
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    });
    _teks3D(canvas, proyeksi, 'READY', 0, -0.06, z, 0.18, Colors.white,
        FontWeight.w900);
    _teks3D(canvas, proyeksi, 'Terhubung BLE', 0, -0.26, z, 0.09, _hijau,
        FontWeight.w700);
  }

  void _gambarLayarPeta(
    Canvas canvas,
    _Proyeksi Function(_V3) proyeksi,
    Offset Function(double, double) titik,
    double skala,
    double z,
  ) {
    if (mapTile != null) {
      _transformPlane(canvas, proyeksi, 0, 0.30, z, () {
        final src = Rect.fromLTWH(
          0,
          0,
          mapTile!.width.toDouble(),
          mapTile!.height.toDouble(),
        );
        const dst = Rect.fromLTWH(-0.95, -1.12, 1.90, 2.24);
        canvas.drawImageRect(
          mapTile!,
          src,
          dst,
          Paint()..filterQuality = FilterQuality.high,
        );
      });
      // Titik posisi GPS biru asli di tengah peta.
      final Offset posisi = titik(0, 0.28);
      canvas.drawCircle(
        posisi,
        skala * 0.085,
        Paint()..color = const Color(0xFF1E6BF1).withValues(alpha: 0.26),
      );
      canvas.drawCircle(posisi, skala * 0.055, Paint()..color = Colors.white);
      canvas.drawCircle(
        posisi,
        skala * 0.038,
        Paint()..color = const Color(0xFF1E6BF1),
      );
      return;
    }
      // Jalan-jalan peta samar saat offline.
      final Paint jalan = Paint()
        ..color = const Color(0xFF2E6EA6)
        ..strokeWidth = math.max(1, skala * 0.018)
        ..style = PaintingStyle.stroke;
      const List<List<double>> garisJalan = [
        [-0.62, 0.75, 0.62, 0.95],
        [-0.62, 0.25, 0.62, 0.05],
        [-0.62, -0.35, 0.62, -0.55],
        [-0.35, 1.36, -0.15, -0.76],
        [0.25, 1.36, 0.42, -0.76],
        [-0.62, 1.05, 0.1, -0.76],
      ];
      for (final List<double> g in garisJalan) {
        canvas.drawLine(titik(g[0], g[1]), titik(g[2], g[3]), jalan);
      }
      // Sungai melengkung.
      final Path sungai = Path()
        ..moveTo(titik(0.48, 1.36).dx, titik(0.48, 1.36).dy)
        ..quadraticBezierTo(
          titik(0.2, 0.45).dx,
          titik(0.2, 0.45).dy,
          titik(0.5, -0.76).dx,
          titik(0.5, -0.76).dy,
        );
      canvas.drawPath(
        sungai,
        Paint()
          ..color = const Color(0xFF1D5C99)
          ..strokeWidth = math.max(2, skala * 0.07)
          ..style = PaintingStyle.stroke,
      );

    // Rute cyan.
    const List<List<double>> rute = [
      [-0.08, -0.72],
      [-0.08, -0.25],
      [0.12, -0.12],
      [0.12, 0.18],
      [-0.12, 0.34],
      [-0.12, 0.68],
      [0.05, 0.92],
    ];
    final Path jalurRute = Path();
    for (int i = 0; i < rute.length; i++) {
      final Offset p = titik(rute[i][0], rute[i][1]);
      if (i == 0) {
        jalurRute.moveTo(p.dx, p.dy);
      } else {
        jalurRute.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(
      jalurRute,
      Paint()
        ..color = const Color(0xFF2FE0F2)
        ..strokeWidth = math.max(2.5, skala * 0.045)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    // Titik posisi putih.
    final Offset posisi = titik(-0.08, -0.25);
    canvas.drawCircle(
      posisi,
      skala * 0.085,
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
    canvas.drawCircle(posisi, skala * 0.055, Paint()..color = Colors.white);

    // Banner navigasi atas.
    final Path banner = Path()
      ..addPolygon(
        [
          titik(-0.62, 1.36),
          titik(0.62, 1.36),
          titik(0.62, 1.02),
          titik(-0.62, 1.02),
        ],
        true,
      );
    canvas.drawPath(banner, Paint()..color = const Color(0xFF1599B8));
    _teks3D(
      canvas,
      proyeksi,
      '↑  Gg. Mangga',
      0,
      1.19,
      z,
      0.16,
      Colors.white,
      FontWeight.w700,
    );
    _teks3D(
      canvas,
      proyeksi,
      'Kemudian  ↩',
      -0.30,
      0.90,
      z,
      0.105,
      const Color(0xFFBDEFF7),
      FontWeight.w600,
    );

    // Tombol kompas dan cari bulat di kanan bawah layar.
    _tombolLayar(canvas, titik(0.42, -0.28), skala * 0.11, true);
    _tombolLayar(canvas, titik(0.42, -0.58), skala * 0.11, false);
  }

  void _tombolLayar(Canvas canvas, Offset pusat, double r, bool kompas) {
    canvas.drawCircle(
      pusat,
      r,
      Paint()..color = const Color(0xFF10222E).withValues(alpha: 0.88),
    );
    final Paint garis = Paint()
      ..color = Colors.white
      ..strokeWidth = math.max(1.2, r * 0.16)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    if (kompas) {
      final Path jarum = Path()
        ..moveTo(pusat.dx, pusat.dy - r * 0.55)
        ..lineTo(pusat.dx + r * 0.3, pusat.dy + r * 0.35)
        ..lineTo(pusat.dx, pusat.dy + r * 0.12)
        ..lineTo(pusat.dx - r * 0.3, pusat.dy + r * 0.35)
        ..close();
      canvas.drawPath(jarum, Paint()..color = const Color(0xFFFF7A45));
    } else {
      canvas.drawCircle(
        pusat.translate(-r * 0.12, -r * 0.12),
        r * 0.34,
        garis,
      );
      canvas.drawLine(
        pusat.translate(r * 0.16, r * 0.16),
        pusat.translate(r * 0.5, r * 0.5),
        garis,
      );
    }
  }

  void _gambarBelakang(
    Canvas canvas,
    _Proyeksi Function(_V3) proyeksi,
  ) {
    const double z = -_AlatPainter._tebal - 0.002;
    final backPts = _roundedProfile(0.71, 1.53, -0.83, 0.15, cornerSteps: 4);
    final Path backClip = Path()
      ..addPolygon(
        [for (final p in backPts) proyeksi(_V3(p.x, p.y, z)).titik],
        true,
      );
    canvas.save();
    canvas.clipPath(backClip);
    _bintik(canvas, proyeksi, z, false);

    // Proyeksikan seluruh logo belah ketupat + sepeda + teks KAYUH tepat di bidang 3D belakang.
    _transformPlane(canvas, proyeksi, 0, 0.62, z, backFace: true, () {
      final Path logo = Path()
        ..moveTo(0, -0.43)
        ..lineTo(0.34, 0)
        ..lineTo(0, 0.43)
        ..lineTo(-0.34, 0)
        ..close();
      canvas.drawPath(logo, Paint()..color = Colors.white);

      final Paint sepeda = Paint()
        ..color = _oranye
        ..strokeWidth = 0.036
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawCircle(const Offset(-0.135, 0.11), 0.082, sepeda);
      canvas.drawCircle(const Offset(0.135, 0.11), 0.082, sepeda);
      canvas.drawLine(const Offset(-0.135, 0.11), const Offset(0.01, -0.09), sepeda);
      canvas.drawLine(const Offset(0.01, -0.09), const Offset(0.135, 0.11), sepeda);
      canvas.drawLine(const Offset(0.01, -0.09), const Offset(-0.02, 0.11), sepeda);
    });

    _teks3D(
      canvas,
      proyeksi,
      'KAYUAH',
      0,
      -0.12,
      z,
      0.24,
      Colors.white,
      FontWeight.w800,
      backFace: true,
    );
    _teks3D(
      canvas,
      proyeksi,
      'JEJAK BY KAYUAH · PADANG',
      0,
      -0.38,
      z,
      0.095,
      Colors.white.withValues(alpha: 0.85),
      FontWeight.w600,
      backFace: true,
    );
    canvas.restore();
  }

  void _transformPlane(
    Canvas canvas,
    _Proyeksi Function(_V3) proyeksi,
    double mx,
    double my,
    double z,
    VoidCallback draw, {
    bool backFace = false,
  }) {
    final Offset pCenter = proyeksi(_V3(mx, my, z)).titik;
    final Offset dx = backFace
        ? proyeksi(_V3(mx - 0.5, my, z)).titik -
            proyeksi(_V3(mx + 0.5, my, z)).titik
        : proyeksi(_V3(mx + 0.5, my, z)).titik -
            proyeksi(_V3(mx - 0.5, my, z)).titik;
    final Offset dyDown = proyeksi(_V3(mx, my - 0.5, z)).titik -
        proyeksi(_V3(mx, my + 0.5, z)).titik;
    final m = Matrix4(
      dx.dx,
      dx.dy,
      0,
      0,
      dyDown.dx,
      dyDown.dy,
      0,
      0,
      0,
      0,
      1,
      0,
      pCenter.dx,
      pCenter.dy,
      0,
      1,
    );
    canvas.save();
    canvas.transform(m.storage);
    draw();
    canvas.restore();
  }

  void _teks3D(
    Canvas canvas,
    _Proyeksi Function(_V3) proyeksi,
    String teks,
    double mx,
    double my,
    double z,
    double modelHeight,
    Color warna,
    FontWeight berat, {
    bool backFace = false,
  }) {
    const double baseFontSize = 32.0;
    final TextPainter pelukis = TextPainter(
      text: TextSpan(
        text: teks,
        style: TextStyle(
          color: warna,
          fontSize: baseFontSize,
          fontWeight: berat,
          letterSpacing: 0.4,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    final double s = modelHeight / baseFontSize;
    _transformPlane(canvas, proyeksi, mx, my, z, backFace: backFace, () {
      canvas.save();
      canvas.scale(s, s);
      pelukis.paint(
        canvas,
        Offset(-pelukis.width / 2, -pelukis.height / 2),
      );
      canvas.restore();
    });
  }
}
