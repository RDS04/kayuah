part of 'kayuh_device_screen.dart';

extension _KayuhDeviceWidgets on _KayuhDeviceScreenState {
  Widget _buildTopOverlay(bool terhubung, bool mencari) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          children: [
            Material(
              color: Colors.white.withValues(alpha: 0.10),
              shape: CircleBorder(
                side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(context).pop(),
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Perangkat',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Alat di stangmu',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const Spacer(),
            _LabelStatus(
              label: _labelStatus,
              warna: terhubung ? _hijau : (mencari ? _cyan : _oranye),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SudutChip(label: 'Depan', onTap: () => _keSudut(0)),
            const SizedBox(width: 8),
            _SudutChip(label: 'Belakang', onTap: () => _keSudut(math.pi)),
          ],
        ),
      ],
    );
  }

  Widget _buildConnectedBanner() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutBack,
      builder: (context, t, child) {
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.86 + 0.14 * t, child: child),
        );
      },
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: _hijau.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _hijau.withValues(alpha: 0.65)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle_rounded, color: _hijau, size: 17),
              const SizedBox(width: 8),
              Text(
                'Berhasil terhubung ke ${_ble.deviceName}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomSheet(bool terhubung, bool mencari) {
    final batText = _ble.batteryPercent != null
        ? '${_ble.batteryPercent}%'
        : (terhubung ? '—' : '—');
    final gpsText = _ble.satellites > 0
        ? '${_ble.satellites} sat'
        : (_ble.lat != null ? 'OK' : '—');
    final rssiText = _ble.rssiDbm != null ? '${_ble.rssiDbm} dBm' : '—';

    return Container(
      decoration: const BoxDecoration(
        color: _panelGelap,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: _garisGelap)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  terhubung ? _ble.deviceName : 'JEJAK by Kayuah',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                const Text(
                  'Bluetooth BLE · GPS',
                  style: TextStyle(
                    color: _abu,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _InfoPerangkat(label: 'BATERAI', nilai: batText),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _InfoPerangkat(label: 'GPS', nilai: gpsText),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _InfoPerangkat(label: 'SINYAL BLE', nilai: rssiText),
                ),
              ],
            ),
            if (terhubung) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _ble.sendCommand('START'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: _garisGelap),
                      ),
                      child: const Text('Mulai Alat'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _ble.sendCommand(
                        _ble.deviceRecState == 2 ? 'RESUME' : 'PAUSE',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: _garisGelap),
                      ),
                      child: Text(
                        _ble.deviceRecState == 2 ? 'Lanjut' : 'Jeda',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _ble.sendCommand('STOP'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _oranye,
                        side: const BorderSide(color: _oranye),
                      ),
                      child: const Text('Stop'),
                    ),
                  ),
                ],
              ),
            ],
            if (_ble.errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _ble.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Color(0xFFFF8A65)),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: mencari ? null : _hubungkan,
              style: FilledButton.styleFrom(
                backgroundColor: _oranye,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: mencari
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      terhubung
                          ? Icons.bluetooth_connected
                          : Icons.bluetooth,
                      size: 20,
                    ),
              label: Text(
                mencari
                    ? 'Mencari JEJAK by Kayuah…'
                    : (terhubung ? 'Putuskan' : 'Hubungkan'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              terhubung
                  ? 'Terhubung langsung ke perangkat via Bluetooth BLE.'
                  : 'Nyalakan Bluetooth HP & perangkat JEJAK by Kayuah, lalu ketuk Hubungkan.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5, color: _abu),
            ),
          ],
        ),
      ),
    );
  }
}

class _LabelStatus extends StatelessWidget {
  const _LabelStatus({required this.label, required this.warna});

  final String label;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _SudutChip extends StatelessWidget {
  const _SudutChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoPerangkat extends StatelessWidget {
  const _InfoPerangkat({required this.label, required this.nilai});

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: _kartuGelap,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _garisGelap),
      ),
      child: Column(
        children: [
          Text(
            nilai,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              letterSpacing: 1.0,
              color: _abu,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ikon vektor HD perangkat Kayuh untuk tombol header Beranda.
class _DeviceIconPainter extends CustomPainter {
  const _DeviceIconPainter({required this.connected});

  final bool connected;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Bodi oranye membulat dengan gradasi halus.
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.16, h * 0.06, w * 0.68, h * 0.88),
      Radius.circular(w * 0.16),
    );
    canvas.drawRRect(
      bodyRect.shift(const Offset(0, 1.0)),
      Paint()..color = Colors.black.withValues(alpha: 0.12),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF06A32), Color(0xFFD94F1E), Color(0xFFB83E14)],
        ).createShader(bodyRect.outerRect),
    );

    // Layar gelap di dalam casing.
    final screenRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.25, h * 0.17, w * 0.50, h * 0.58),
      Radius.circular(w * 0.08),
    );
    canvas.drawRRect(
      screenRect,
      Paint()..color = const Color(0xFF102A43),
    );

    // Garis rute cyan & titik GPS mini di layar.
    final route = Path()
      ..moveTo(w * 0.36, h * 0.62)
      ..lineTo(w * 0.44, h * 0.46)
      ..lineTo(w * 0.58, h * 0.38)
      ..lineTo(w * 0.54, h * 0.26);
    canvas.drawPath(
      route,
      Paint()
        ..color = const Color(0xFF2FE0F2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(
      Offset(w * 0.54, h * 0.26),
      1.7,
      Paint()..color = Colors.white,
    );

    // Tombol bawah & LED status koneksi.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.41, h * 0.81, w * 0.18, h * 0.055),
        const Radius.circular(2),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.72),
    );
    canvas.drawCircle(
      Offset(w * 0.76, h * 0.15),
      3.0,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(w * 0.76, h * 0.15),
      2.2,
      Paint()
        ..color = connected
            ? const Color(0xFF2ECC71)
            : const Color(0xFF8C949E),
    );
  }

  @override
  bool shouldRepaint(_DeviceIconPainter old) => old.connected != connected;
}
