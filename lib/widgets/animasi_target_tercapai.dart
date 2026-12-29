// Animasi pencapaian target kalori harian KAYUAH — versi EKSTREM & GACOR.
//
// Cara pakai dari Beranda, saat kalori hari ini mencapai target:
//
//   KayuahAnimasiTarget.tampilkan(
//     context,
//     kalori: kaloriHariIni,
//     target: targetKalori,
//   );

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

part 'animasi_target_assets.dart';
part 'animasi_target_painters.dart';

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
    _partikel = List.generate(200, (i) {
      final jenis = i % 4;
      late final Offset asal;
      late final Offset kecepatan;
      if (jenis == 0) {
        final sudut = acak.nextDouble() * math.pi * 2;
        final laju = 0.25 + acak.nextDouble() * 0.55;
        asal = const Offset(0.5, 0.36);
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
        pusat: Offset(0.15 + acak.nextDouble() * 0.7, 0.10 + acak.nextDouble() * 0.45),
        warna: _warna[acak.nextInt(_warna.length - 1)],
        mulai: 0.08 + i * 0.11,
        biji: acak.nextInt(1 << 30),
      );
    });

    _utama = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200))..forward();
    _putar = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
    _denyut = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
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
              // Latar radial dramatis dari coklat-oranye gelap ke aspal pekat.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.25),
                    radius: 1.15,
                    colors: [Color(0xFF3E2212), Color(0xFF17191C), Color(0xFF0E1012)],
                  ),
                ),
              ),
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
                        putar: _putar.value * math.pi * 2,
                        gelombangT: _tahap(t, 0.14, 0.68),
                      ),
                      const SizedBox(height: 16),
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
                                fontSize: 62,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.5,
                                fontFeatures: [FontFeature.tabularFigures()],
                                shadows: [Shadow(color: KayuahAnimasiTarget.oranye, blurRadius: 20)],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'KKAL',
                              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 1.5),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: KayuahAnimasiTarget.kuning.withValues(alpha: 0.35)),
                        ),
                        child: Text(
                          'dari target ${widget.target} kkal hari ini · $persen% tercapai',
                          style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Transform.scale(
                        scale: math.max(0.0, tombolT),
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: FilledButton.styleFrom(
                            backgroundColor: KayuahAnimasiTarget.oranye,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 52, vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(color: KayuahAnimasiTarget.kuning, width: 2.5),
                            ),
                            elevation: 10,
                            shadowColor: KayuahAnimasiTarget.oranye,
                            textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic),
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

/// Piala emas berilustrasi, dua medali berpita, cincin api bersegmen berputar,
/// dan lencana belah ketupat KAYUAH berlapis emas & oranye.
class _PialaDanLencana extends StatelessWidget {
  const _PialaDanLencana({
    required this.t,
    required this.lencanaScale,
    required this.denyut,
    required this.putar,
    required this.gelombangT,
  });

  final double t;
  final double lencanaScale;
  final double denyut;
  final double putar;
  final double gelombangT;

  @override
  Widget build(BuildContext context) {
    final pialaMasuk = Curves.elasticOut.transform(t <= 0.18 ? 0 : math.min(1, (t - 0.18) / 0.30));
    final melayang = math.sin(denyut * math.pi * 2) * 5;
    final ayun = math.sin(denyut * math.pi * 2) * 0.08;

    return SizedBox(
      width: 280,
      height: 256,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (gelombangT > 0 && gelombangT < 1) ...[
            Transform.scale(
              scale: 0.85 + gelombangT * 1.05,
              child: Container(
                width: 174,
                height: 174,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: KayuahAnimasiTarget.kuning.withValues(alpha: (1 - gelombangT) * 0.75),
                    width: 4,
                  ),
                ),
              ),
            ),
            Transform.scale(
              scale: 0.70 + gelombangT * 0.85,
              child: Container(
                width: 164,
                height: 164,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: KayuahAnimasiTarget.oranye.withValues(alpha: (1 - gelombangT) * 0.65),
                    width: 3,
                  ),
                ),
              ),
            ),
          ],
          Positioned(
            top: 42,
            child: CustomPaint(
              size: const Size(198, 198),
              painter: _CincinApiPainter(putar: putar, denyut: denyut),
            ),
          ),
          Positioned(
            top: 62,
            child: Transform.scale(
              scale: lencanaScale,
              child: SizedBox(
                width: 156,
                height: 156,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.rotate(
                      angle: math.pi / 4,
                      child: Container(
                        width: 122,
                        height: 122,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFF36B36), KayuahAnimasiTarget.oranye, Color(0xFFA9340E)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: KayuahAnimasiTarget.kuning, width: 3.5),
                          boxShadow: [
                            BoxShadow(
                              color: KayuahAnimasiTarget.oranye.withValues(alpha: 0.65),
                              blurRadius: 28,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.directions_bike, color: Colors.white, size: 40),
                        const SizedBox(height: 2),
                        RichText(
                          text: const TextSpan(
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 2),
                            children: [
                              TextSpan(text: 'KA', style: TextStyle(color: Colors.white)),
                              TextSpan(text: 'Y', style: TextStyle(color: KayuahAnimasiTarget.kuning)),
                              TextSpan(text: 'UA', style: TextStyle(color: Colors.white)),
                              TextSpan(text: 'H', style: TextStyle(color: KayuahAnimasiTarget.kuning)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Icon(Icons.check_rounded, color: Colors.white, size: 20),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Piala emas custom painter di atas lencana.
          Positioned(
            top: 0,
            child: Transform.scale(
              scale: math.max(0.0, pialaMasuk),
              child: Transform.translate(
                offset: Offset(0, melayang),
                child: CustomPaint(
                  size: const Size(68, 66),
                  painter: _TrophyAssetPainter(kilau: denyut),
                ),
              ),
            ),
          ),
          // Medali kiri (bintang).
          Positioned(
            left: 8,
            top: 94,
            child: Transform.scale(
              scale: math.max(0.0, pialaMasuk),
              child: Transform.rotate(
                angle: ayun,
                child: const CustomPaint(
                  size: Size(54, 68),
                  painter: _MedalAssetPainter(ribbonColor: KayuahAnimasiTarget.biru, isCheck: false),
                ),
              ),
            ),
          ),
          // Medali kanan (centang).
          Positioned(
            right: 8,
            top: 94,
            child: Transform.scale(
              scale: math.max(0.0, pialaMasuk),
              child: Transform.rotate(
                angle: -ayun,
                child: const CustomPaint(
                  size: Size(54, 68),
                  painter: _MedalAssetPainter(ribbonColor: KayuahAnimasiTarget.hijau, isCheck: true),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
                          shadows: const [Shadow(color: KayuahAnimasiTarget.oranye, blurRadius: 18)],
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
