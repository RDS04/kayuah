import 'dart:math' as math;

import 'package:battery_plus/battery_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';

import '../services/recording_controller.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_widgets.dart';

/// Live tracking keselamatan.
///
/// UI, kode bagikan, dan tampilan keluarga sudah diimplementasikan.
/// Posisi langsung ke HP keluarga membutuhkan internet dan backend/relay
/// (server yang meneruskan posisi), yang belum termasuk dalam paket ini.
/// Karena itu layar ini tidak berpura-pura bahwa keluarga sudah menerima
/// posisi hanya karena kode dibagikan.
class LiveTrackingScreen extends StatefulWidget {
  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;
  final RecordingController? controller;

  const LiveTrackingScreen({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
    this.controller,
  });

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> {
  late AppSettings _settings;
  int? _batteryLevel;

  @override
  void initState() {
    super.initState();
    _settings = widget.settings;
    _loadBattery();
  }

  Future<void> _loadBattery() async {
    try {
      final level = await Battery().batteryLevel;
      if (mounted) setState(() => _batteryLevel = level);
    } catch (_) {
      // Baterai hanya informasi pendukung di tampilan keluarga.
    }
  }

  void _update(AppSettings settings) {
    setState(() => _settings = settings);
    widget.onSettingsChanged(settings);
  }

  String _generateCode() {
    final random = math.Random.secure();
    final number = 1000 + random.nextInt(9000);
    return 'KAYUH-$number';
  }

  Future<void> _copyCode() async {
    final code = _settings.liveCode.isEmpty ? _generateCode() : _settings.liveCode;
    if (_settings.liveCode.isEmpty) {
      _update(_settings.copyWith(liveCode: code));
    }
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Kode $code disalin.')),
    );
  }

  Future<void> _shareCode() async {
    final code = _settings.liveCode.isEmpty ? _generateCode() : _settings.liveCode;
    if (_settings.liveCode.isEmpty) {
      _update(_settings.copyWith(liveCode: code));
    }
    await Share.share(
      'Halo, aku sedang beraktivitas dengan Kayuh. Kode live tracking keselamatanku: $code. '
      'Catatan: tautan posisi langsung aktif setelah layanan relay Kayuh tersedia.',
      subject: 'Live tracking keselamatan Kayuh',
    );
  }

  void _toggleActive() {
    if (_settings.liveActive) {
      _update(
        _settings.copyWith(
          liveActive: false,
          clearLiveStartedAt: true,
        ),
      );
      return;
    }
    _update(
      _settings.copyWith(
        liveActive: true,
        liveCode: _settings.liveCode.isEmpty ? _generateCode() : _settings.liveCode,
        liveStartedAt: DateTime.now(),
      ),
    );
  }

  String get _remainingLabel {
    final started = _settings.liveStartedAt;
    if (!_settings.liveActive || started == null) return 'Belum aktif';
    final ends = started.add(Duration(hours: _settings.liveDurationHours));
    final remaining = ends.difference(DateTime.now());
    if (remaining.isNegative) return 'Durasi selesai';
    return 'Sisa ${formatDurationLong(remaining.inSeconds)}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Live Tracking Keselamatan')),
      body: KayuhBackground(
        seed: 3,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            KayuhCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.forest.withValues(alpha: 0.14),
                        child: const Icon(
                          Icons.shield_outlined,
                          color: AppColors.forest,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _settings.liveActive
                                  ? 'Live tracking aktif'
                                  : 'Bagikan posisi ke keluarga',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '${_settings.liveRecipient} · ${_settings.liveDurationHours} jam · $_remainingLabel',
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _settings.liveActive,
                        onChanged: (_) => _toggleActive(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.signOrange.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.signOrange.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Text(
                      'Jujur soal batasnya: kode dan tampilan keluarga sudah siap, '
                      'tetapi posisi langsung ke HP keluarga membutuhkan internet '
                      'dan server relay. Backend itu belum termasuk, jadi keluarga '
                      'belum menerima posisi hanya dari kode ini.',
                      style: TextStyle(height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const SectionTitle(
              title: 'Penerima keluarga',
              subtitle: 'Siapa yang boleh melihat posisimu saat aktif?',
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final recipient in const ['Ibu', 'Ayah', 'Keluarga lain'])
                  ChoiceChip(
                    label: Text(recipient),
                    selected: _settings.liveRecipient == recipient,
                    onSelected: (_) {
                      _update(_settings.copyWith(liveRecipient: recipient));
                    },
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const SectionTitle(
              title: 'Durasi berbagi',
              subtitle: 'Berbagi berhenti otomatis setelah durasi selesai.',
            ),
            const SizedBox(height: 10),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 1, label: Text('1 jam')),
                ButtonSegment(value: 2, label: Text('2 jam')),
                ButtonSegment(value: 4, label: Text('4 jam')),
                ButtonSegment(value: 8, label: Text('8 jam')),
              ],
              selected: {_settings.liveDurationHours},
              onSelectionChanged: (value) {
                _update(_settings.copyWith(liveDurationHours: value.first));
              },
            ),
            const SizedBox(height: 18),
            KayuhCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle(
                    title: 'Kode bagikan',
                    subtitle: 'Keluarga memasukkan kode ini di tautan Kayuh.',
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.asphalt,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      _settings.liveCode.isEmpty
                          ? 'KAYUH-••••'
                          : _settings.liveCode,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _copyCode,
                          icon: const Icon(Icons.copy),
                          label: const Text('Salin kode'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _shareCode,
                          icon: const Icon(Icons.share_outlined),
                          label: const Text('Bagikan'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () {
                        _update(_settings.copyWith(liveCode: _generateCode()));
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Buat kode baru'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _toggleActive,
                icon: Icon(
                  _settings.liveActive
                      ? Icons.stop_circle_outlined
                      : Icons.play_circle_outline,
                ),
                label: Text(
                  _settings.liveActive
                      ? 'Hentikan live tracking'
                      : 'Aktifkan live tracking',
                ),
              ),
            ),
            const SizedBox(height: 22),
            const SectionTitle(
              title: 'Tampilan keluarga',
              subtitle: 'Seperti ini yang akan dilihat penerima.',
            ),
            const SizedBox(height: 10),
            _FamilyPreview(
              settings: _settings,
              controller: widget.controller,
              batteryLevel: _batteryLevel,
            ),
          ],
        ),
      ),
    );
  }
}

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
                        '© OpenStreetMap contributors',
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
