// Animasi pencapaian target kalori harian KAYUAH — versi EKSTREM.
//
// Cara pakai dari Beranda, saat kalori hari ini mencapai target:
//
//   KayuahAnimasiTarget.tampilkan(
//     context,
//     kalori: kaloriHariIni,
//     target: targetKalori,
//   );
//
// Untuk tombol contoh / putar ulang, panggil fungsi yang sama.
//
// Catatan:
// - Tanpa package tambahan: hanya AnimationController + CustomPainter.
// - Panggil hanya sekali per hari dari sisi Beranda (simpan tanggal
//   terakhir animasi ditampilkan di shared_preferences).
// - Menghormati pengaturan kurangi gerak (disableAnimations):
//   bila aktif, yang tampil hanya banner sederhana tanpa perayaan.

import 'dart:math' as math;

import 'package:flutter/material.dart';

class KayuahAnimasiTarget {
  KayuahAnimasiTarget._();

  static const Color oranye = Color(0xFFD94F1E);
  static const Color hijau = Color(0xFF2E7D4F);
  static const Color biru = Color(0xFF2563EB);
  static const Color kuning = Color(0xFFF2B705);
  static const Color aspal = Color(0xFF17191C);

  /// Tampilkan perayaan full-screen target kalori tercapai.
  static Future<void> tampilkan(
    BuildContext context, {
    required int kalori,
    required int target,
  }) {
    final kurangiGerak = MediaQuery.of(context).disableAnimations;
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Target kalori tercapai',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, animation, secondaryAnimation) {
        if (kurangiGerak) {
          return _BannerSederhana(kalori: kalori, target: target);
        }
        return _PerayaanEkstrem(kalori: kalori, target: target);
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }
}

/// Banner sederhana untuk mode kurangi gerak.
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
                  shape: const StadiumBorder(
                    side: BorderSide(color: KayuahAnimasiTarget.kuning, width: 2),
                  ),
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

/// Overlay perayaan ekstrem: konfeti, kembang api, sinar berputar,
/// gelombang cincin, lencana belah ketupat menghentak, piala & medali,
/// teks huruf demi huruf, dan angka kalori menghitung naik.
class _PerayaanEkstrem extends StatefulWidget {
  const _PerayaanEkstrem({required this.kalori, required this.target});

  final int kalori;
  final int target;

  @override
  State<_PerayaanEkstrem> createState() => _PerayaanEkstremState();
}

class _PerayaanEkstremState extends State<_PerayaanEkstrem>
    with TickerProviderStateMixin {
  late final AnimationController _utama;
  late final AnimationController _putar;
  late final AnimationController _denyut;
  late final List<_Partikel> _partikel;
  late final List<_KembangApi> _kembangApi;

  static const List<Color> _warna = [
    KayuahAnimasiTarget.oranye,
    KayuahAnimasiTarget.hijau,
    KayuahAnimasiTarget.biru,
    KayuahAnimasiTarget.kuning,
    Colors.white,
  ];

  @override
  void initState() {
    super.initState();
    final acak = math.Random(20261229);

    // Partikel konfeti: ledakan tengah + meriam kiri/kanan + hujan atas (200 partikel agar mulus 60fps).
    _partikel = List.generate(200, (i) {
      final jenis = i % 4;
      late final Offset asal;
      late final Offset kecepatan;
      if (jenis == 0) {
        final sudut = acak.nextDouble() * math.pi * 2;
        final laju = 0.25 + acak.nextDouble() * 0.55;
        asal = const Offset(0.5, 0.38);
        kecepatan = Offset(math.cos(sudut) * laju, math.sin(sudut) * laju);
      } else if (jenis == 1) {
        asal = const Offset(0.02, 0.98);
        kecepatan = Offset(0.35 + acak.nextDouble() * 0.45, -(0.75 + acak.nextDouble() * 0.55));
      } else if (jenis == 2) {
        asal = const Offset(0.98, 0.98);
        kecepatan = Offset(-(0.35 + acak.nextDouble() * 0.45), -(0.75 + acak.nextDouble() * 0.55));
      } else {
        asal = Offset(acak.nextDouble(), -0.05);
        kecepatan = Offset((acak.nextDouble() - 0.5) * 0.12, 0.35 + acak.nextDouble() * 0.4);
      }
      return _Partikel(
        asal: asal,
        kecepatan: kecepatan,
        warna: _warna[acak.nextInt(_warna.length)],
        ukuran: 5 + acak.nextDouble() * 8,
        putaran: acak.nextDouble() * math.pi * 2,
        lajuPutar: (acak.nextDouble() - 0.5) * 14,
        tunda: acak.nextDouble() * 0.25,
        lingkaran: acak.nextBool(),
      );
    });

    _kembangApi = List.generate(7, (i) {
      return _KembangApi(
        pusat: Offset(0.15 + acak.nextDouble() * 0.7, 0.12 + acak.nextDouble() * 0.45),
        warna: _warna[acak.nextInt(_warna.length - 1)],
        mulai: 0.08 + i * 0.11,
        biji: acak.nextInt(1 << 30),
      );
    });

    _utama = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200))..forward();
    _putar = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();
    _denyut = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _utama.dispose();
    _putar.dispose();
    _denyut.dispose();
    super.dispose();
  }

  double _tahap(double t, double mulai, double selesai) {
    if (t <= mulai) return 0;
    if (t >= selesai) return 1;
    return (t - mulai) / (selesai - mulai);
  }

  @override
  Widget build(BuildContext context) {
    final persen = widget.target == 0 ? 100 : (widget.kalori * 100 / widget.target).round();

    return Material(
      color: Colors.transparent,
      child: AnimatedBuilder(
        animation: Listenable.merge([_utama, _putar, _denyut]),
        builder: (context, child) {
          final t = _utama.value;

          // Getar layar singkat saat lencana menghentak.
          final getarT = _tahap(t, 0.10, 0.30);
          final getar = getarT == 0 || getarT == 1
              ? Offset.zero
              : Offset(
                  math.sin(getarT * math.pi * 10) * 7 * (1 - getarT),
                  math.cos(getarT * math.pi * 8) * 5 * (1 - getarT),
                );

          final lencanaT = Curves.elasticOut.transform(_tahap(t, 0.06, 0.42));
          final angkaT = Curves.easeOutCubic.transform(_tahap(t, 0.30, 0.78));
          final angka = (widget.kalori * angkaT).round();
          final tombolT = Curves.easeOutBack.transform(_tahap(t, 0.80, 0.95));

          return Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: KayuahAnimasiTarget.aspal.withValues(alpha: 0.95)),
              CustomPaint(painter: _PelukisSinar(sudut: _putar.value * math.pi * 2)),
              CustomPaint(painter: _PelukisPartikel(t: t, partikel: _partikel, kembangApi: _kembangApi)),
              Transform.translate(
                offset: getar,
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _PialaDanLencana(
                        t: t,
                        lencanaScale: math.max(0.0, lencanaT),
                        denyut: _denyut.value,
                        gelombangT: _tahap(t, 0.14, 0.65),
                      ),
                      const SizedBox(height: 18),
                      _TeksMenghentak(t: t),
                      const SizedBox(height: 14),
                      Transform.scale(
                        scale: 0.72 + 0.28 * angkaT,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '$angka',
                              style: const TextStyle(
                                color: KayuahAnimasiTarget.kuning,
                                fontSize: 60,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'KKAL',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'dari target ${widget.target} kkal hari ini · $persen% tercapai',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 30),
                      Transform.scale(
                        scale: math.max(0.0, tombolT),
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: FilledButton.styleFrom(
                            backgroundColor: KayuahAnimasiTarget.oranye,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 46, vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(color: KayuahAnimasiTarget.kuning, width: 2.5),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          child: const Text('Mantap!'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Piala emas di atas, dua medali di kiri-kanan, dan lencana belah ketupat KAYUAH
/// lengkap dengan cincin api & gelombang cincin menyebar keluar.
class _PialaDanLencana extends StatelessWidget {
  const _PialaDanLencana({
    required this.t,
    required this.lencanaScale,
    required this.denyut,
    required this.gelombangT,
  });

  final double t;
  final double lencanaScale;
  final double denyut;
  final double gelombangT;

  @override
  Widget build(BuildContext context) {
    final pialaMasuk = Curves.elasticOut.transform(t <= 0.18 ? 0 : math.min(1, (t - 0.18) / 0.30));
    final melayang = math.sin(denyut * math.pi * 2) * 5;
    final skalaCincin = 1 + denyut * 0.08;

    return SizedBox(
      width: 270,
      height: 245,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (gelombangT > 0 && gelombangT < 1)
            Transform.scale(
              scale: 0.9 + gelombangT * 0.95,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: KayuahAnimasiTarget.kuning.withValues(alpha: (1 - gelombangT) * 0.75),
                    width: 4,
                  ),
                ),
              ),
            ),
          Positioned(
            top: 44,
            child: Transform.scale(
              scale: skalaCincin,
              child: Container(
                width: 176,
                height: 176,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: KayuahAnimasiTarget.oranye.withValues(alpha: 0.60 + denyut * 0.40),
                    width: 5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: KayuahAnimasiTarget.oranye.withValues(alpha: 0.45 + denyut * 0.35),
                      blurRadius: 34 + denyut * 20,
                      spreadRadius: 4,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 58,
            child: Transform.scale(
              scale: lencanaScale,
              child: SizedBox(
                width: 152,
                height: 152,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.rotate(
                      angle: math.pi / 4,
                      child: Container(
                        width: 118,
                        height: 118,
                        decoration: BoxDecoration(
                          color: KayuahAnimasiTarget.oranye,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white, width: 3.5),
                        ),
                      ),
                    ),
                    const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.directions_bike, color: Colors.white, size: 42),
                        SizedBox(height: 2),
                        Text(
                          'KAYUAH',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                        SizedBox(height: 2),
                        Icon(Icons.check_rounded, color: Colors.white, size: 20),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            child: Transform.scale(
              scale: math.max(0.0, pialaMasuk),
              child: Transform.translate(
                offset: Offset(0, melayang),
                child: const Icon(Icons.emoji_events, color: KayuahAnimasiTarget.kuning, size: 62),
              ),
            ),
          ),
          Positioned(
            left: 12,
            top: 95,
            child: Transform.scale(
              scale: math.max(0.0, pialaMasuk),
              child: Transform.translate(
                offset: Offset(0, -melayang),
                child: const Icon(Icons.military_tech, color: KayuahAnimasiTarget.kuning, size: 46),
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: 95,
            child: Transform.scale(
              scale: math.max(0.0, pialaMasuk),
              child: Transform.translate(
                offset: Offset(0, -melayang),
                child: const Icon(Icons.verified_rounded, color: KayuahAnimasiTarget.kuning, size: 42),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tulisan TARGET TERCAPAI! yang menghentak huruf demi huruf.
class _TeksMenghentak extends StatelessWidget {
  const _TeksMenghentak({required this.t});

  final double t;

  static const List<String> _baris = ['TARGET', 'TERCAPAI!'];

  @override
  Widget build(BuildContext context) {
    var index = 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var b = 0; b < _baris.length; b++)
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < _baris[b].length; i++)
                Builder(
                  builder: (context) {
                    final mulai = 0.34 + (index++) * 0.022;
                    final p = t <= mulai ? 0.0 : math.min(1.0, (t - mulai) / 0.16);
                    final skala = Curves.elasticOut.transform(p);
                    return Transform.scale(
                      scale: math.max(0.0, skala),
                      child: Text(
                        _baris[b][i],
                        style: TextStyle(
                          color: b == 0 ? Colors.white : KayuahAnimasiTarget.kuning,
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          letterSpacing: 1,
                          height: 1.05,
                          shadows: const [
                            Shadow(color: KayuahAnimasiTarget.oranye, blurRadius: 18),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
      ],
    );
  }
}

class _Partikel {
  const _Partikel({
    required this.asal,
    required this.kecepatan,
    required this.warna,
    required this.ukuran,
    required this.putaran,
    required this.lajuPutar,
    required this.tunda,
    required this.lingkaran,
  });

  final Offset asal;
  final Offset kecepatan;
  final Color warna;
  final double ukuran;
  final double putaran;
  final double lajuPutar;
  final double tunda;
  final bool lingkaran;
}

class _KembangApi {
  const _KembangApi({
    required this.pusat,
    required this.warna,
    required this.mulai,
    required this.biji,
  });

  final Offset pusat;
  final Color warna;
  final double mulai;
  final int biji;
}

/// Sinar cahaya berputar dari tengah layar.
class _PelukisSinar extends CustomPainter {
  const _PelukisSinar({required this.sudut});

  final double sudut;

  @override
  void paint(Canvas canvas, Size size) {
    final tengah = Offset(size.width / 2, size.height * 0.36);
    final jari = size.longestSide;
    final cat = Paint()..color = KayuahAnimasiTarget.oranye.withValues(alpha: 0.11);
    const jumlah = 14;
    for (var i = 0; i < jumlah; i++) {
      final a = sudut + i * math.pi * 2 / jumlah;
      const lebar = 0.09;
      final jalan = Path()
        ..moveTo(tengah.dx, tengah.dy)
        ..lineTo(tengah.dx + math.cos(a - lebar) * jari, tengah.dy + math.sin(a - lebar) * jari)
        ..lineTo(tengah.dx + math.cos(a + lebar) * jari, tengah.dy + math.sin(a + lebar) * jari)
        ..close();
      canvas.drawPath(jalan, cat);
    }
  }

  @override
  bool shouldRepaint(_PelukisSinar oldDelegate) => oldDelegate.sudut != sudut;
}

/// Konfeti (gravitasi + putaran) dan kembang api beruntun.
class _PelukisPartikel extends CustomPainter {
  const _PelukisPartikel({
    required this.t,
    required this.partikel,
    required this.kembangApi,
  });

  final double t;
  final List<_Partikel> partikel;
  final List<_KembangApi> kembangApi;

  @override
  void paint(Canvas canvas, Size size) {
    final detik = t * 4.2;

    for (final p in partikel) {
      final umur = detik - p.tunda * 4.2;
      if (umur < 0) continue;
      final x = (p.asal.dx + p.kecepatan.dx * umur) * size.width;
      final y = (p.asal.dy + p.kecepatan.dy * umur + 0.16 * umur * umur) * size.height;
      if (y > size.height + 30) continue;
      final pudar = (1 - (umur / 4.2)).clamp(0.0, 1.0);
      final cat = Paint()..color = p.warna.withValues(alpha: pudar);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.putaran + p.lajuPutar * umur);
      if (p.lingkaran) {
        canvas.drawCircle(Offset.zero, p.ukuran / 2, cat);
      } else {
        canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.ukuran, height: p.ukuran * 0.55), cat);
      }
      canvas.restore();
    }

    for (final k in kembangApi) {
      final umur = (t - k.mulai) / 0.30;
      if (umur < 0 || umur > 1) continue;
      final pusat = Offset(k.pusat.dx * size.width, k.pusat.dy * size.height);
      final acak = math.Random(k.biji);
      final cat = Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 36; i++) {
        final sudut = acak.nextDouble() * math.pi * 2;
        final laju = 60 + acak.nextDouble() * 145;
        final jarak = laju * Curves.easeOut.transform(umur);
        final ekor = jarak * 0.72;
        cat.color = k.warna.withValues(alpha: 1 - umur);
        canvas.drawLine(
          pusat + Offset(math.cos(sudut) * ekor, math.sin(sudut) * ekor),
          pusat + Offset(math.cos(sudut) * jarak, math.sin(sudut) * jarak),
          cat,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PelukisPartikel oldDelegate) => oldDelegate.t != t;
}
