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

  Widget _buildBottomSheet(bool terhubung, bool mencari) {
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
            const Row(
              children: [
                Text(
                  'Kayuh ESP32-S3',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Spacer(),
                Text(
                  'Bluetooth BLE · microSD',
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
                  child: _InfoPerangkat(
                    label: 'BATERAI',
                    nilai: terhubung ? '78%' : '—',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _InfoPerangkat(
                    label: 'GPS',
                    nilai: terhubung ? '±4 m' : '—',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _InfoPerangkat(
                    label: 'SINYAL BLE',
                    nilai: terhubung ? '−62 dBm' : '—',
                  ),
                ),
              ],
            ),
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
                    ? 'Mencari perangkat…'
                    : (terhubung ? 'Putuskan' : 'Hubungkan'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Di pratinjau ini koneksinya simulasi — siap disambungkan ke alat asli lewat BLE.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: _abu),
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
