part of 'animasi_target_tercapai.dart';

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
