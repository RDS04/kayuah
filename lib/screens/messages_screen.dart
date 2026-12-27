import 'package:material_ui/material_ui.dart';

import '../models/activity.dart';
import '../services/app_update_service.dart';
import '../services/kayuh_ble_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'kayuh_device_screen.dart';

/// Tombol ikon Pesan untuk header Beranda, tepat di sebelah tombol Perangkat.
class KayuhMessageButton extends StatelessWidget {
  const KayuhMessageButton({
    super.key,
    required this.onTap,
    this.hasUnread = false,
  });

  final VoidCallback onTap;
  final bool hasUnread;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppUpdateService.instance,
      builder: (context, _) {
        final showDot = hasUnread || AppUpdateService.instance.hasUpdate;
        return Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
            side: const BorderSide(color: Color(0xFFE3E0DA)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: onTap,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.mail_outline_rounded,
                    size: 20,
                    color: Color(0xFF232323),
                  ),
                  if (showDot)
                    Positioned(
                      right: 7,
                      top: 7,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.signOrange,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Halaman Pesan & Notifikasi Kayuah.
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({
    super.key,
    required this.activities,
    required this.userName,
  });

  final List<ActivityModel> activities;
  final String userName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final greetingName =
        userName.trim().isNotEmpty ? userName.trim() : 'Pesepeda Padang';
    final latest = activities.isNotEmpty ? activities.first : null;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: const Text(
          'Pesan',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          AppUpdateService.instance,
          KayuhBleService.instance,
        ]),
        builder: (context, _) {
          final updater = AppUpdateService.instance;
          final ble = KayuhBleService.instance;
          final update = updater.availableUpdate;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              if (update != null)
                _messageCard(
                  context,
                  icon: Icons.system_update_rounded,
                  accent: AppColors.signOrange,
                  title: 'Pembaruan Tersedia · v${update.version}',
                  body: update.notes,
                  time: 'Baru saja',
                  trailing: FilledButton(
                    onPressed: updater.downloading
                        ? null
                        : updater.downloadAndInstallUpdate,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.signOrange,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(updater.downloading ? 'Mengunduh…' : 'Update'),
                  ),
                ),
              _messageCard(
                context,
                icon: ble.isConnected
                    ? Icons.bluetooth_connected
                    : Icons.memory_outlined,
                accent: ble.isConnected ? AppColors.forest : AppColors.asphalt,
                title: ble.isConnected
                    ? 'Perangkat ${ble.deviceName} Terhubung'
                    : 'Status Perangkat KAYUAH',
                body: ble.isConnected
                    ? 'Bluetooth BLE aktif. Baterai ${ble.batteryPercent ?? 100}% · Sinyal ${ble.rssiDbm ?? '-'} dBm.'
                    : 'Hubungkan perangkat Arduino UNO R4 (Kayuh-R4) lewat tombol Perangkat di Beranda.',
                time: ble.isConnected ? 'Aktif' : 'Siap',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const KayuhDeviceScreen(),
                    ),
                  );
                },
              ),
              if (latest != null)
                _messageCard(
                  context,
                  icon: Icons.directions_bike,
                  accent: AppColors.signOrange,
                  title: 'Aktivitas Terakhir: ${latest.title}',
                  body:
                      'Jarak ${formatDistance(latest.distanceMeters)} dalam ${formatDuration(latest.durationSeconds)} '
                      '(rata-rata ${formatSpeed(latest.avgSpeedKmh)}).',
                  time: formatDateTime(latest.startTime),
                ),
              _messageCard(
                context,
                icon: Icons.waving_hand_outlined,
                accent: AppColors.forest,
                title: 'Selamat datang, $greetingName!',
                body:
                    'Rekam rute sepeda, lari, jalan, motor, atau mobil secara offline maupun online. Semua riwayat tersimpan rapi di akunmu.',
                time: 'Info KAYUAH',
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _messageCard(
    BuildContext context, {
    required IconData icon,
    required Color accent,
    required String title,
    required String body,
    required String time,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          time,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(height: 10),
                      trailing,
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
