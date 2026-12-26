// Perangkat 3D Kayuh/KAYUAH — tombol header + layar pratinjau 3D.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

part 'kayuh_device_painter.dart';
part 'kayuh_device_faces.dart';
part 'kayuh_device_widgets.dart';

/// Warna identitas KAYUAH.
const Color _oranye = Color(0xFFD94F1E);
const Color _aspal = Color(0xFF232323);
const Color _abu = Color(0xFF9EA4AB);
const Color _garis = Color(0xFFE3E0DA);
const Color _hijau = Color(0xFF2ECC71);
const Color _cyan = Color(0xFF19C2D8);
const Color _panelGelap = Color(0xFF15181C);
const Color _kartuGelap = Color(0xFF1E2228);
const Color _garisGelap = Color(0xFF2D323B);

/// Tombol ikon perangkat untuk header Beranda, di sebelah tombol plus.
class KayuhDeviceButton extends StatelessWidget {
  const KayuhDeviceButton({
    super.key,
    this.onPressed,
    this.connected = false,
    this.onConnectionChanged,
  });

  final VoidCallback? onPressed;
  final bool connected;
  final ValueChanged<bool>? onConnectionChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: _garis),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onPressed ??
            () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => KayuhDeviceScreen(
                    onConnectionChanged: onConnectionChanged,
                  ),
                ),
              );
            },
        child: SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Icon(Icons.memory_outlined, size: 21, color: _aspal),
              if (connected)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFF1E7A46),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _StatusKoneksi { terputus, mencari, terhubung }

/// Layar perangkat: model 3D alat ESP32-S3 dengan studio gelap & inersia halus.
class KayuhDeviceScreen extends StatefulWidget {
  const KayuhDeviceScreen({super.key, this.onConnectionChanged});

  final ValueChanged<bool>? onConnectionChanged;

  @override
  State<KayuhDeviceScreen> createState() => _KayuhDeviceScreenState();
}

class _KayuhDeviceScreenState extends State<KayuhDeviceScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ticker;
  Timer? _timerKoneksi;

  double _yaw = -0.55;
  double _pitch = 0.22;
  double _zoom = 1.0;
  double _velYaw = 0.0;
  double _velPitch = 0.0;
  double? _targetYaw;
  double? _targetPitch;
  bool _menyeret = false;
  DateTime _sentuhanTerakhir = DateTime.now().subtract(
    const Duration(seconds: 10),
  );
  Duration _elapsed = Duration.zero;
  Duration _elapsedTerakhir = Duration.zero;
  _StatusKoneksi _status = _StatusKoneksi.terputus;
  ui.Image? _mapTileImage;

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(days: 1),
    )
      ..addListener(_tick)
      ..forward();
    unawaited(_loadRealMapTile());
  }

  Future<void> _loadRealMapTile() async {
    try {
      final uri = Uri.parse(
        'https://tile.openstreetmap.org/15/25517/16468.png',
      );
      final resp = await http
          .get(uri, headers: const {'User-Agent': 'kayuh-flutter-app/1.1'})
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200 || !mounted) return;
      final codec = await ui.instantiateImageCodec(resp.bodyBytes);
      final frame = await codec.getNextFrame();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() => _mapTileImage = frame.image);
    } catch (_) {
      // Offline: tetap gunakan peta vektor bawaan di layar alat.
    }
  }

  @override
  void dispose() {
    _timerKoneksi?.cancel();
    _ticker.dispose();
    _mapTileImage?.dispose();
    super.dispose();
  }

  void _tick() {
    final Duration sekarang = _ticker.lastElapsedDuration ?? Duration.zero;
    final double rawDt =
        (sekarang - _elapsedTerakhir).inMicroseconds / 1000000.0;
    _elapsedTerakhir = sekarang;
    if (rawDt <= 0) return;
    final double dt = rawDt.clamp(0.001, 0.05);

    bool berubah = _status == _StatusKoneksi.mencari;
    if (_targetYaw != null) {
      final double k = 1.0 - math.exp(-8.5 * dt);
      final double dy = _targetYaw! - _yaw;
      final double dp = (_targetPitch ?? 0.22) - _pitch;
      if (dy.abs() < 0.0015 && dp.abs() < 0.0015) {
        _yaw = _targetYaw!;
        _pitch = _targetPitch ?? 0.22;
        _targetYaw = null;
        _targetPitch = null;
      } else {
        _yaw += dy * k;
        _pitch += dp * k;
      }
      berubah = true;
    } else if (!_menyeret) {
      if (_velYaw.abs() > 0.005 || _velPitch.abs() > 0.005) {
        _yaw += _velYaw * dt;
        _pitch = (_pitch + _velPitch * dt).clamp(-1.15, 1.15);
        final double redam = math.exp(-4.2 * dt);
        _velYaw *= redam;
        _velPitch *= redam;
        berubah = true;
      } else if (DateTime.now().difference(_sentuhanTerakhir) >
          const Duration(milliseconds: 2200)) {
        _yaw += dt * 0.42;
        berubah = true;
      }
    }

    if (berubah && mounted) {
      setState(() => _elapsed = sekarang);
    }
  }

  void _sentuh() {
    _sentuhanTerakhir = DateTime.now();
    _targetYaw = null;
    _targetPitch = null;
  }

  void _keSudut(double sudut) {
    const double duaPi = math.pi * 2;
    double tujuan = sudut;
    while (tujuan - _yaw > math.pi) {
      tujuan -= duaPi;
    }
    while (tujuan - _yaw < -math.pi) {
      tujuan += duaPi;
    }
    setState(() {
      _velYaw = 0;
      _velPitch = 0;
      _targetYaw = tujuan;
      _targetPitch = 0.20;
      _sentuhanTerakhir = DateTime.now();
    });
  }

  void _hubungkan() {
    if (_status == _StatusKoneksi.terhubung) {
      _timerKoneksi?.cancel();
      setState(() => _status = _StatusKoneksi.terputus);
      widget.onConnectionChanged?.call(false);
      return;
    }
    if (_status == _StatusKoneksi.mencari) return;
    setState(() => _status = _StatusKoneksi.mencari);
    _timerKoneksi?.cancel();
    _timerKoneksi = Timer(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() => _status = _StatusKoneksi.terhubung);
      widget.onConnectionChanged?.call(true);
    });
  }

  Color get _warnaLed {
    switch (_status) {
      case _StatusKoneksi.terhubung:
        return _hijau;
      case _StatusKoneksi.mencari:
        final bool nyala = (_elapsed.inMilliseconds ~/ 280).isEven;
        return nyala ? _cyan : const Color(0xFF0E5A66);
      case _StatusKoneksi.terputus:
        return const Color(0xFF8A4A2B);
    }
  }

  String get _labelStatus {
    switch (_status) {
      case _StatusKoneksi.terhubung:
        return 'Terhubung';
      case _StatusKoneksi.mencari:
        return 'Mencari…';
      case _StatusKoneksi.terputus:
        return 'Belum terhubung';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool terhubung = _status == _StatusKoneksi.terhubung;
    final bool mencari = _status == _StatusKoneksi.mencari;
    return Scaffold(
      backgroundColor: const Color(0xFF12161B),
      body: Column(
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.05),
                  radius: 0.95,
                  colors: [
                    Color(0xFF232933),
                    Color(0xFF14181F),
                    Color(0xFF0D1014),
                  ],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: GestureDetector(
                        onScaleStart: (_) {
                          _menyeret = true;
                          _velYaw = 0;
                          _velPitch = 0;
                          _sentuh();
                        },
                        onScaleUpdate: (details) {
                          final double dx = details.focalPointDelta.dx;
                          final double dy = details.focalPointDelta.dy;
                          setState(() {
                            _yaw += dx * 0.011;
                            _pitch = (_pitch + dy * 0.0085)
                                .clamp(-1.15, 1.15)
                                .toDouble();
                            _velYaw = (dx * 0.55).clamp(-6.0, 6.0);
                            _velPitch = (dy * 0.35).clamp(-4.0, 4.0);
                            if (details.scale != 1.0) {
                              _zoom = (_zoom * details.scale)
                                  .clamp(0.7, 1.75)
                                  .toDouble();
                            }
                            _sentuhanTerakhir = DateTime.now();
                          });
                        },
                        onScaleEnd: (_) {
                          _menyeret = false;
                          _sentuhanTerakhir = DateTime.now();
                        },
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: _AlatPainter(
                              yaw: _yaw,
                              pitch: _pitch,
                              zoom: _zoom,
                              warnaLed: _warnaLed,
                              mapTile: _mapTileImage,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      top: 12,
                      child: _buildTopOverlay(terhubung, mencari),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 14,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                          ),
                          child: const Text(
                            'Seret untuk memutar · cubit untuk zoom',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _buildBottomSheet(terhubung, mencari),
        ],
      ),
    );
  }
}
