// Perangkat 3D Kayuh/KAYUAH — tombol header + layar pratinjau 3D.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../services/kayuh_ble_service.dart';
import '../services/mapbox_config.dart';

part 'kayuh_device_painter.dart';
part 'kayuh_device_faces.dart';
part 'kayuh_device_widgets.dart';

/// Warna identitas KAYUAH.
const Color _oranye = Color(0xFFD94F1E);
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
    return ListenableBuilder(
      listenable: KayuhBleService.instance,
      builder: (context, _) {
        final isLiveConnected = connected || KayuhBleService.instance.isConnected;
        return Material(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
            side: BorderSide(
              color: isLiveConnected
                  ? const Color(0xFF1E7A46).withValues(alpha: 0.45)
                  : _garis,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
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
              child: Center(
                child: CustomPaint(
                  size: const Size(26, 26),
                  painter: _DeviceIconPainter(connected: isLiveConnected),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Layar perangkat: model 3D alat + koneksi BLE nyata ke Arduino R4 / ESP32-S3.
class KayuhDeviceScreen extends StatefulWidget {
  const KayuhDeviceScreen({super.key, this.onConnectionChanged});

  final ValueChanged<bool>? onConnectionChanged;

  @override
  State<KayuhDeviceScreen> createState() => _KayuhDeviceScreenState();
}

class _KayuhDeviceScreenState extends State<KayuhDeviceScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ticker;
  final KayuhBleService _ble = KayuhBleService.instance;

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
  ui.Image? _mapTileImage;
  bool _wasConnected = false;
  DateTime? _connectAnimAt;

  @override
  void initState() {
    super.initState();
    _wasConnected = _ble.isConnected;
    _ble.addListener(_onBleChanged);
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(days: 1),
    )
      ..addListener(_tick)
      ..forward();
    unawaited(_loadRealMapTile());
  }

  void _onBleChanged() {
    widget.onConnectionChanged?.call(_ble.isConnected);
    if (!_wasConnected && _ble.isConnected) {
      _connectAnimAt = DateTime.now();
      _keSudut(0);
    } else if (!_ble.isConnected) {
      _connectAnimAt = null;
    }
    _wasConnected = _ble.isConnected;
    if (mounted) setState(() {});
  }

  double get _connectPulse {
    final at = _connectAnimAt;
    if (at == null) return 0.0;
    final ms = DateTime.now().difference(at).inMilliseconds;
    if (ms >= 1800) return 1.0;
    return (ms / 1800.0).clamp(0.0, 1.0);
  }

  Future<void> _loadRealMapTile() async {
    try {
      var lat = _ble.lat ?? -0.9492;
      var lng = _ble.lng ?? 100.3543;
      if (_ble.lat == null) {
        try {
          final pos = await Geolocator.getLastKnownPosition();
          if (pos != null) {
            lat = pos.latitude;
            lng = pos.longitude;
          }
        } catch (_) {}
      }
      const zoom = 16;
      const n = 1 << zoom;
      final xFrac = (lng + 180.0) / 360.0 * n;
      final latRad = lat * math.pi / 180.0;
      final yFrac = (1.0 -
              math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi) /
          2.0 *
          n;
      final tx = xFrac.floor();
      final ty = yFrac.floor();
      const offsets = [
        (0, 0),
        (1, 0),
        (0, 1),
        (1, 1),
      ];
      final images = await Future.wait(
        offsets.map((o) => _fetchTileImage(zoom, tx + o.$1, ty + o.$2)),
      );
      if (!mounted || images.every((e) => e == null)) {
        for (final img in images) {
          img?.dispose();
        }
        return;
      }
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      for (var i = 0; i < offsets.length; i++) {
        final img = images[i];
        if (img == null) continue;
        canvas.drawImage(
          img,
          Offset(offsets[i].$1 * 256.0, offsets[i].$2 * 256.0),
          Paint(),
        );
        img.dispose();
      }
      final picture = recorder.endRecording();
      final stitched = await picture.toImage(512, 512);
      if (!mounted) {
        stitched.dispose();
        return;
      }
      setState(() => _mapTileImage = stitched);
    } catch (_) {
      // Offline: tetap gunakan peta vektor bawaan di layar alat.
    }
  }

  Future<ui.Image?> _fetchTileImage(int z, int x, int y) async {
    final urls = [
      MapboxConfig.tileDownloadUrl(z, x, y),
      'https://tile.openstreetmap.org/$z/$x/$y.png',
    ];
    for (final url in urls) {
      try {
        final resp = await http
            .get(
              Uri.parse(url),
              headers: const {'User-Agent': 'kayuh-flutter-app/1.1'},
            )
            .timeout(const Duration(seconds: 5));
        if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
          final codec = await ui.instantiateImageCodec(resp.bodyBytes);
          final frame = await codec.getNextFrame();
          return frame.image;
        }
      } catch (_) {}
    }
    return null;
  }

  @override
  void dispose() {
    _ble.removeListener(_onBleChanged);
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

    bool berubah = _ble.isBusy || (_connectAnimAt != null && _connectPulse < 1.0);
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

  Future<void> _hubungkan() async {
    if (_ble.isConnected) {
      await _ble.disconnect();
    } else {
      await _ble.connectToKayuh();
    }
  }

  Color get _warnaLed {
    switch (_ble.status) {
      case KayuhBleStatus.connected:
        return _hijau;
      case KayuhBleStatus.scanning:
      case KayuhBleStatus.connecting:
        final bool nyala = (_elapsed.inMilliseconds ~/ 280).isEven;
        return nyala ? _cyan : const Color(0xFF0E5A66);
      case KayuhBleStatus.disconnected:
        return const Color(0xFF8A4A2B);
    }
  }

  String get _labelStatus {
    switch (_ble.status) {
      case KayuhBleStatus.connected:
        return 'Terhubung · ${_ble.deviceName}';
      case KayuhBleStatus.scanning:
        return 'Mencari Kayuh-R4…';
      case KayuhBleStatus.connecting:
        return 'Menyambungkan…';
      case KayuhBleStatus.disconnected:
        return 'Belum terhubung';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool terhubung = _ble.isConnected;
    final bool mencari = _ble.isBusy;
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
                              connectPulse: _connectPulse,
                              isConnected: terhubung,
                              isSearching: mencari,
                              floatY: math.sin(
                                      _elapsed.inMicroseconds / 1e6 * 1.6) *
                                  0.025,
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
                    if (terhubung && _connectAnimAt != null)
                      Positioned(
                        left: 16,
                        right: 16,
                        top: 98,
                        child: _buildConnectedBanner(),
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
