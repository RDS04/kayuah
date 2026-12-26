part of 'kayuh_device_screen.dart';

// ---------------------------------------------------------------------------
// Model 3D prosedural halus: casing membulat (beveled rounded-box),
// pencahayaan studio terarah + kilau spekular, tanpa garis tepi kaku.
// ---------------------------------------------------------------------------

class _V3 {
  const _V3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  _V3 operator +(_V3 lain) => _V3(x + lain.x, y + lain.y, z + lain.z);

  double dot(_V3 lain) => x * lain.x + y * lain.y + z * lain.z;

  _V3 normalized() {
    final len = math.sqrt(x * x + y * y + z * z);
    if (len < 1e-6) return const _V3(0, 0, 1);
    return _V3(x / len, y / len, z / len);
  }
}

class _Proyeksi {
  const _Proyeksi(this.titik, this.z, this.skala);

  final Offset titik;
  final double z;
  final double skala;
}

enum _DetailWajah { tidakAda, depan, belakang }

class _Wajah {
  const _Wajah(
    this.titik,
    this.normal,
    this.warna, {
    this.detail = _DetailWajah.tidakAda,
    this.kilau = 0.12,
  });

  final List<_V3> titik;
  final _V3 normal;
  final Color warna;
  final _DetailWajah detail;
  final double kilau;
}

class _AlatPainter extends CustomPainter {
  const _AlatPainter({
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.warnaLed,
    this.mapTile,
  });

  final double yaw;
  final double pitch;
  final double zoom;
  final Color warnaLed;
  final ui.Image? mapTile;

  static const double _lebar = 0.80;
  static const double _atas = 1.62;
  static const double _bawah = -0.92;
  static const double _tebal = 0.25;

  static final _V3 _cahayaUtama = const _V3(0.35, 0.55, 0.76).normalized();
  static final _V3 _cahayaSamping = const _V3(-0.65, 0.20, 0.45).normalized();

  _V3 _putar(_V3 p) {
    final double cy = math.cos(yaw);
    final double sy = math.sin(yaw);
    final double cp = math.cos(pitch);
    final double sp = math.sin(pitch);
    final double x1 = p.x * cy + p.z * sy;
    final double z1 = -p.x * sy + p.z * cy;
    final double y2 = p.y * cp - z1 * sp;
    final double z2 = p.y * sp + z1 * cp;
    return _V3(x1, y2, z2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double unit = math.min(size.width / 4.3, size.height / 4.7) * zoom;
    final Offset pusat = Offset(size.width / 2, size.height / 2 + unit * 0.18);

    _Proyeksi proyeksi(_V3 p) {
      final _V3 r = _putar(p);
      final double perspektif = 7.2 / (7.2 - r.z);
      return _Proyeksi(
        Offset(
          pusat.dx + r.x * unit * perspektif,
          pusat.dy - r.y * unit * perspektif,
        ),
        r.z,
        unit * perspektif,
      );
    }

    final List<_Wajah> wajah = <_Wajah>[];
    _tambahCasingHalus(wajah);
    // Sirip dudukan/antena atas dengan sudut miring halus.
    _tambahKotakBulat(
      wajah,
      const _V3(0, 1.73, -0.11),
      const _V3(0.92, 0.22, 0.13),
      const Color(0xFFD64C1B),
    );
    _tambahKotakBulat(
      wajah,
      const _V3(-0.28, 1.67, -0.02),
      const _V3(0.14, 0.12, 0.14),
      const Color(0xFFC24315),
    );
    _tambahKotakBulat(
      wajah,
      const _V3(0.28, 1.67, -0.02),
      const _V3(0.14, 0.12, 0.14),
      const Color(0xFFC24315),
    );

    // Pelat dudukan + leher + klem stang gelap.
    _tambahKotakBulat(
      wajah,
      const _V3(0, -1.00, 0),
      const _V3(0.84, 0.13, 0.56),
      const Color(0xFF282B30),
      kilau: 0.20,
    );
    _tambahSilinderY(
      wajah,
      -1.02,
      -1.85,
      0,
      0,
      0.16,
      const Color(0xFF33373E),
      kilau: 0.24,
    );
    _tambahSilinderX(
      wajah,
      -0.30,
      0.30,
      -1.95,
      0.24,
      const Color(0xFF26292E),
      kilau: 0.22,
    );

    // Stang metalik halus + grip karet kiri-kanan.
    _tambahSilinderX(
      wajah,
      -1.68,
      1.68,
      -1.95,
      0.13,
      const Color(0xFFAAB2B8),
      kilau: 0.45,
    );
    _tambahSilinderX(
      wajah,
      -1.72,
      -1.08,
      -1.95,
      0.17,
      const Color(0xFF1E2024),
      kilau: 0.14,
    );
    _tambahSilinderX(
      wajah,
      1.08,
      1.72,
      -1.95,
      0.17,
      const Color(0xFF1E2024),
      kilau: 0.14,
    );

    // Aura studio hangat + bayangan lantai lembut.
    final _Proyeksi aura = proyeksi(const _V3(0, 0.2, -0.5));
    canvas.drawCircle(
      aura.titik,
      unit * 2.0,
      Paint()
        ..color = _oranye.withValues(alpha: 0.13)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 46),
    );
    final _Proyeksi bayangan = proyeksi(const _V3(0, -2.26, 0));
    canvas.drawOval(
      Rect.fromCenter(
        center: bayangan.titik,
        width: unit * 3.1,
        height: unit * 0.42,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.48)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );

    final List<({ _Wajah wajah, double z, _V3 normal })> siap =
        <({ _Wajah wajah, double z, _V3 normal })>[];
    for (final _Wajah w in wajah) {
      final _V3 normal = _putar(w.normal).normalized();
      if (normal.z <= -0.04) continue;
      double jumlahZ = 0;
      for (final _V3 p in w.titik) {
        jumlahZ += _putar(p).z;
      }
      siap.add((wajah: w, z: jumlahZ / w.titik.length, normal: normal));
    }
    siap.sort((a, b) => a.z.compareTo(b.z));

    for (final item in siap) {
      final List<Offset> titik =
          item.wajah.titik.map((p) => proyeksi(p).titik).toList();
      final Path jalur = Path()..addPolygon(titik, true);
      final double difus = math.max(0.0, item.normal.dot(_cahayaUtama));
      final double rim = math.max(0.0, item.normal.dot(_cahayaSamping)) * 0.25;
      final double cahaya = (0.56 + 0.46 * difus + rim).clamp(0.42, 1.12);
      final double spekular =
          math.pow(difus, 6).toDouble() * item.wajah.kilau;
      final Color warnaIsi = _shade(item.wajah.warna, cahaya, spekular);
      // Tambah stroke tipis sewarna untuk menutup celah sub-pixel antar strip.
      canvas.drawPath(jalur, Paint()..color = warnaIsi);
      canvas.drawPath(
        jalur,
        Paint()
          ..color = warnaIsi
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..strokeJoin = StrokeJoin.round,
      );
      if (item.wajah.detail == _DetailWajah.depan) {
        _gambarDepan(canvas, proyeksi);
      } else if (item.wajah.detail == _DetailWajah.belakang) {
        _gambarBelakang(canvas, proyeksi);
      }
    }
  }

  /// Menghasilkan profil persegi panjang membulat di bidang XY.
  List<({double x, double y, double nx, double ny})> _roundedProfile(
    double halfW,
    double topY,
    double bottomY,
    double radius, {
    int cornerSteps = 5,
  }) {
    final pts = <({double x, double y, double nx, double ny})>[];
    final corners = [
      (cx: halfW - radius, cy: topY - radius, a0: 0.0),
      (cx: -halfW + radius, cy: topY - radius, a0: math.pi / 2),
      (cx: -halfW + radius, cy: bottomY + radius, a0: math.pi),
      (cx: halfW - radius, cy: bottomY + radius, a0: 3 * math.pi / 2),
    ];
    for (final c in corners) {
      for (var i = 0; i <= cornerSteps; i++) {
        final a = c.a0 + (math.pi / 2) * (i / cornerSteps);
        final nx = math.cos(a);
        final ny = math.sin(a);
        pts.add((
          x: c.cx + radius * nx,
          y: c.cy + radius * ny,
          nx: nx,
          ny: ny,
        ));
      }
    }
    return pts;
  }

  void _tambahCasingHalus(List<_Wajah> wajah) {
    const double rLuar = 0.22;
    const double rDalam = 0.16;
    const double inset = 0.075;
    const double zMid = _tebal - 0.065;

    final luar = _roundedProfile(_lebar, _atas, _bawah, rLuar);
    final dalam = _roundedProfile(
      _lebar - inset,
      _atas - inset,
      _bawah + inset,
      rDalam,
    );

    final depanPoly = <_V3>[for (final p in dalam) _V3(p.x, p.y, _tebal)];
    final belakangPoly = <_V3>[
      for (final p in dalam.reversed) _V3(p.x, p.y, -_tebal),
    ];
    wajah.add(_Wajah(
      depanPoly,
      const _V3(0, 0, 1),
      _oranye,
      detail: _DetailWajah.depan,
      kilau: 0.14,
    ));
    wajah.add(_Wajah(
      belakangPoly,
      const _V3(0, 0, -1),
      _oranye,
      detail: _DetailWajah.belakang,
      kilau: 0.14,
    ));

    final n = luar.length;
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final nx = (luar[i].nx + luar[j].nx) / 2;
      final ny = (luar[i].ny + luar[j].ny) / 2;

      // Bevel depan (halus melengkung).
      wajah.add(_Wajah(
        [
          _V3(dalam[i].x, dalam[i].y, _tebal),
          _V3(dalam[j].x, dalam[j].y, _tebal),
          _V3(luar[j].x, luar[j].y, zMid),
          _V3(luar[i].x, luar[i].y, zMid),
        ],
        _V3(nx * 0.65, ny * 0.65, 0.76),
        const Color(0xFFE25B28),
        kilau: 0.28,
      ));

      // Dinding samping.
      wajah.add(_Wajah(
        [
          _V3(luar[i].x, luar[i].y, zMid),
          _V3(luar[j].x, luar[j].y, zMid),
          _V3(luar[j].x, luar[j].y, -zMid),
          _V3(luar[i].x, luar[i].y, -zMid),
        ],
        _V3(nx, ny, 0),
        const Color(0xFFD24B1B),
        kilau: 0.18,
      ));

      // Bevel belakang.
      wajah.add(_Wajah(
        [
          _V3(luar[i].x, luar[i].y, -zMid),
          _V3(luar[j].x, luar[j].y, -zMid),
          _V3(dalam[j].x, dalam[j].y, -_tebal),
          _V3(dalam[i].x, dalam[i].y, -_tebal),
        ],
        _V3(nx * 0.65, ny * 0.65, -0.76),
        const Color(0xFFBE4015),
        kilau: 0.18,
      ));
    }
  }

  void _tambahKotakBulat(
    List<_Wajah> wajah,
    _V3 pusat,
    _V3 ukuran,
    Color warna, {
    double kilau = 0.16,
  }) {
    final double x = ukuran.x / 2;
    final double y = ukuran.y / 2;
    final double z = ukuran.z / 2;
    final _V3 a = pusat + _V3(-x, y, z);
    final _V3 b = pusat + _V3(x, y, z);
    final _V3 c = pusat + _V3(x, -y, z);
    final _V3 d = pusat + _V3(-x, -y, z);
    final _V3 e = pusat + _V3(-x, y, -z);
    final _V3 f = pusat + _V3(x, y, -z);
    final _V3 g = pusat + _V3(x, -y, -z);
    final _V3 h = pusat + _V3(-x, -y, -z);
    wajah.add(_Wajah([a, b, c, d], const _V3(0, 0, 1), warna, kilau: kilau));
    wajah.add(_Wajah([f, e, h, g], const _V3(0, 0, -1), warna, kilau: kilau));
    wajah.add(_Wajah([b, f, g, c], const _V3(1, 0, 0), warna, kilau: kilau));
    wajah.add(_Wajah([e, a, d, h], const _V3(-1, 0, 0), warna, kilau: kilau));
    wajah.add(_Wajah([e, f, b, a], const _V3(0, 1, 0), warna, kilau: kilau));
    wajah.add(_Wajah([d, c, g, h], const _V3(0, -1, 0), warna, kilau: kilau));
  }

  void _tambahSilinderX(
    List<_Wajah> wajah,
    double x1,
    double x2,
    double yPusat,
    double radius,
    Color warna, {
    double kilau = 0.25,
  }) {
    const int segmen = 24;
    for (int i = 0; i < segmen; i++) {
      final double t1 = i / segmen * math.pi * 2;
      final double t2 = (i + 1) / segmen * math.pi * 2;
      _V3 titik(double x, double t) =>
          _V3(x, yPusat + radius * math.cos(t), radius * math.sin(t));
      final double tengah = (t1 + t2) / 2;
      wajah.add(_Wajah(
        [titik(x1, t1), titik(x2, t1), titik(x2, t2), titik(x1, t2)],
        _V3(0, math.cos(tengah), math.sin(tengah)),
        warna,
        kilau: kilau,
      ));
    }
    for (final double x in [x1, x2]) {
      wajah.add(_Wajah(
        [
          for (int i = 0; i < segmen; i++)
            _V3(
              x,
              yPusat + radius * math.cos(i / segmen * math.pi * 2),
              radius * math.sin(i / segmen * math.pi * 2),
            ),
        ],
        _V3(x == x1 ? -1 : 1, 0, 0),
        warna,
        kilau: kilau * 0.5,
      ));
    }
  }

  void _tambahSilinderY(
    List<_Wajah> wajah,
    double y1,
    double y2,
    double xPusat,
    double zPusat,
    double radius,
    Color warna, {
    double kilau = 0.22,
  }) {
    const int segmen = 18;
    for (int i = 0; i < segmen; i++) {
      final double t1 = i / segmen * math.pi * 2;
      final double t2 = (i + 1) / segmen * math.pi * 2;
      _V3 titik(double y, double t) => _V3(
            xPusat + radius * math.cos(t),
            y,
            zPusat + radius * math.sin(t),
          );
      final double tengah = (t1 + t2) / 2;
      wajah.add(_Wajah(
        [titik(y1, t1), titik(y1, t2), titik(y2, t2), titik(y2, t1)],
        _V3(math.cos(tengah), 0, math.sin(tengah)),
        warna,
        kilau: kilau,
      ));
    }
  }

  Color _shade(Color warna, double cahaya, double spekular) {
    final int r =
        ((warna.r * 255.0 * cahaya) + spekular * 255.0).round().clamp(0, 255);
    final int g =
        ((warna.g * 255.0 * cahaya) + spekular * 255.0).round().clamp(0, 255);
    final int b =
        ((warna.b * 255.0 * cahaya) + spekular * 255.0).round().clamp(0, 255);
    return Color.fromARGB(255, r, g, b);
  }

  void _bintik(
    Canvas canvas,
    _Proyeksi Function(_V3) proyeksi,
    double z,
    bool depan,
  ) {
    final Paint cat = Paint()..color = Colors.white.withValues(alpha: 0.14);
    for (int i = 0; i < 80; i++) {
      final double rx = _acak(i * 3 + (depan ? 1 : 7));
      final double ry = _acak(i * 5 + (depan ? 2 : 11));
      final double x = -(_lebar - 0.10) + rx * (_lebar - 0.10) * 2;
      final double y = (_bawah + 0.10) + ry * ((_atas - _bawah) - 0.20);
      if (depan && x.abs() < 0.65 && y > -0.78 && y < 1.38) continue;
      final _Proyeksi p = proyeksi(_V3(x, y, z));
      canvas.drawCircle(p.titik, math.max(0.6, p.skala * 0.007), cat);
    }
  }

  double _acak(int benih) {
    final double v = math.sin(benih * 127.1) * 43758.5453;
    return v - v.floorToDouble();
  }

  @override
  bool shouldRepaint(_AlatPainter lama) {
    return lama.yaw != yaw ||
        lama.pitch != pitch ||
        lama.zoom != zoom ||
        lama.warnaLed != warnaLed ||
        lama.mapTile != mapTile;
  }
}
