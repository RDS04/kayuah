part of 'live_tracking_screen.dart';

class _FamilyPreview extends StatelessWidget {
  final AppSettings settings;
  final RecordingController? controller;
  final int? batteryLevel;

  const _FamilyPreview({
    required this.settings,
    required this.controller,
    required this.batteryLevel,
  });

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final position = c?.currentPosition;
    final center = position == null
        ? const LatLng(-0.9492, 100.3543)
        : LatLng(position.latitude, position.longitude);
    final route = c?.points.map((p) => LatLng(p.lat, p.lng)).toList() ??
        const <LatLng>[];
    final status = !settings.liveActive
        ? 'Live tracking belum aktif'
        : c == null || !c.isActive
            ? 'Menunggu perekaman dimulai'
            : c.isAutoPaused
                ? 'Berhenti sementara'
                : c.state == RecordingState.paused
                    ? 'Perekaman dijeda'
                    : 'Sedang bergerak';

    return KayuhCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: SizedBox(
              height: 240,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: 15,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.kayuh.kayuh',
                    tileProvider: KayuhOfflineTileProvider.instance,
                  ),
                  if (route.length > 1)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: route,
                          strokeWidth: 5,
                          color: AppColors.leaf,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: center,
                        width: 38,
                        height: 38,
                        child: const KayuhLogo(size: 38),
                      ),
                    ],
                  ),
                  const RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution(
                        'Â© OpenStreetMap contributors',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      settings.liveActive
                          ? Icons.sensors
                          : Icons.sensors_off_outlined,
                      color: settings.liveActive
                          ? AppColors.forest
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        status,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(settings.liveRecipient),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 18,
                  runSpacing: 10,
                  children: [
                    _familyStat(
                      Icons.route,
                      'Jarak',
                      formatDistance(c?.distanceMeters ?? 0),
                    ),
                    _familyStat(
                      Icons.speed,
                      'Kecepatan',
                      formatSpeed(c?.currentSpeedKmh ?? 0),
                    ),
                    _familyStat(
                      Icons.timer_outlined,
                      'Waktu',
                      formatDuration(c?.elapsedSeconds ?? 0),
                    ),
                    _familyStat(
                      Icons.battery_std_outlined,
                      'Baterai HP',
                      batteryLevel == null ? '-' : '$batteryLevel%',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  settings.liveCode.isEmpty
                      ? 'Kode belum dibuat.'
                      : 'Kode: ${settings.liveCode}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _familyStat(IconData icon, String label, String value) {
    return SizedBox(
      width: 132,
      child: Row(
        children: [
          Icon(icon, size: 19, color: AppColors.signOrange),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
