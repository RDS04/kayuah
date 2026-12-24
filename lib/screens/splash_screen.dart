// splash_screen.dart â€” Animasi loading Kayuah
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

part 'splash_painter.dart';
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
