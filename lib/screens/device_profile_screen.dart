import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../models/activity.dart';
import '../models/activity_mode.dart';
import '../services/database_helper.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_widgets.dart';
import '../widgets/target_weight_sheet.dart';
import 'live_tracking_screen.dart';

part 'device_profile_charts.dart';
class DeviceProfileScreen extends StatefulWidget {
  final bool isSenja;
  final ValueChanged<bool> onThemeChanged;
  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;

  const DeviceProfileScreen({
    super.key,
    required this.isSenja,
    required this.onThemeChanged,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  State<DeviceProfileScreen> createState() => DeviceProfileScreenState();
}

class DeviceProfileScreenState extends State<DeviceProfileScreen> {
  List<ActivityModel> _activities = [];
  bool _loadingActivities = true;
  ActivityMode _recordMode = ActivityMode.sepeda;
  ActivityMode _chartMode = ActivityMode.sepeda;
  int? _selectedMonth;
  int? _selectedYear;

  BluetoothAdapterState _adapterState = BluetoothAdapterState.unknown;
  List<ScanResult> _results = [];
  BluetoothDevice? _connected;
  bool _scanning = false;
  String? _message;

  StreamSubscription<BluetoothAdapterState>? _adapterSub;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BluetoothConnectionState>? _connectionSub;

  @override
  void initState() {
    super.initState();
    reload();
    _adapterSub = FlutterBluePlus.adapterState.listen((state) {
      if (!mounted) return;
      setState(() => _adapterState = state);
    });
    _scanSub = FlutterBluePlus.scanResults.listen((results) {
      if (!mounted) return;
      final byId = <String, ScanResult>{};
      for (final result in results) {
        byId[result.device.remoteId.str] = result;
      }
      final list = byId.values.toList()
        ..sort((a, b) {
          final aNamed = a.device.platformName.isNotEmpty ? 0 : 1;
          final bNamed = b.device.platformName.isNotEmpty ? 0 : 1;
          if (aNamed != bNamed) return aNamed - bNamed;
          return b.rssi.compareTo(a.rssi);
        });
      setState(() => _results = list);
    });
  }

  Future<void> reload() async {
    final data = await DatabaseHelper.instance.getAllActivities();
    if (!mounted) return;
    setState(() {
      _activities = data;
      _loadingActivities = false;
    });
  }

  @override
  void dispose() {
    _adapterSub?.cancel();
    _scanSub?.cancel();
    _connectionSub?.cancel();
    FlutterBluePlus.stopScan();
    super.dispose();
  }

  Future<void> _scan() async {
    if (_adapterState != BluetoothAdapterState.on) {
      setState(() {
        _message =
            'Bluetooth belum aktif. Nyalakan Bluetooth di HP, lalu pindai lagi.';
      });
      return;
    }
    setState(() {
      _message = null;
      _scanning = true;
      _results = [];
    });
    try {
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));
    } catch (e) {
      if (mounted) setState(() => _message = 'Pemindaian gagal: $e');
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _connect(BluetoothDevice device) async {
    setState(() => _message = null);
    try {
      await FlutterBluePlus.stopScan();
      await device.connect(timeout: const Duration(seconds: 15));
      _connectionSub?.cancel();
      _connectionSub = device.connectionState.listen((state) {
        if (!mounted) return;
        if (state == BluetoothConnectionState.disconnected) {
          setState(() {
            if (_connected?.remoteId == device.remoteId) {
              _connected = null;
            }
            _message = 'Perangkat terputus.';
          });
        }
      });
      if (!mounted) return;
      setState(() => _connected = device);
    } catch (e) {
      if (mounted) {
        setState(() => _message = 'Gagal menyambung ke perangkat: $e');
      }
    }
  }

  Future<void> _disconnect() async {
    final device = _connected;
    if (device == null) return;
    try {
      await device.disconnect();
    } catch (_) {
      // Status akhir tetap diperbarui lewat stream koneksi.
    }
    if (mounted) setState(() => _connected = null);
  }

  String _deviceName(BluetoothDevice device) {
    final name = device.platformName.trim();
    return name.isEmpty ? 'Perangkat tanpa nama' : name;
  }

  Future<void> _openTargetSettings() async {
    final updated = await showTargetWeightSheet(
      context,
      settings: widget.settings,
      initialSection: TargetSection.berat,
    );
    if (updated != null) widget.onSettingsChanged(updated);
  }
  void _updateState(VoidCallback fn) => setState(fn);


  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bluetoothOn = _adapterState == BluetoothAdapterState.on;
    final settings = widget.settings;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            KayuhLogo(size: 36),
            SizedBox(width: 10),
            Text('Profil'),
          ],
        ),
      ),
      body: KayuhBackground(
        seed: 0,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            KayuhCard(
              child: Row(
                children: [
                  const KayuhLogo(size: 62),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          settings.userName.trim().isNotEmpty
                              ? settings.userName
                              : 'Pesepeda Padang',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          settings.userEmail.trim().isNotEmpty
                              ? '${settings.userEmail} Â· ${_activities.length} aktivitas'
                              : settings.birthDate != null
                                  ? 'Lahir ${formatDate(settings.birthDate!)} Â· ${_activities.length} aktivitas'
                                  : 'Profil lokal Â· ${_activities.length} aktivitas tersimpan di HP ini',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 6),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          avatar: const Icon(
                            Icons.offline_bolt_outlined,
                            size: 16,
                          ),
                          label: Text(
                            '${formatDecimal(settings.currentWeightKg)} kg â†’ '
                            '${formatDecimal(settings.targetWeightKg)} kg',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _recordsCard(),
            const SizedBox(height: 14),
            _chartsCard(),
            const SizedBox(height: 22),
            const SectionTitle(
              title: 'Alat ESP32-S3 (Bluetooth BLE)',
              subtitle:
                  'Pindai dan sambungkan alat perekam rute untuk sinkronisasi.',
            ),
            const SizedBox(height: 8),
            Text(
              bluetoothOn
                  ? 'Bluetooth aktif. Nyalakan alat ESP32-S3, lalu pindai perangkatnya.'
                  : 'Bluetooth belum aktif. Nyalakan Bluetooth untuk menyambungkan alat ESP32-S3.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            if (_message != null) ...[
              MaterialBanner(
                content: Text(_message!),
                actions: [
                  TextButton(
                    onPressed: () => setState(() => _message = null),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (_connected != null)
              KayuhCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(
                    Icons.bluetooth_connected,
                    color: AppColors.forest,
                  ),
                  title: Text(_deviceName(_connected!)),
                  subtitle: const Text('Tersambung Â· siap sinkron rute'),
                  trailing: TextButton(
                    onPressed: _disconnect,
                    child: const Text('Putuskan'),
                  ),
                ),
              )
            else
              FilledButton.icon(
                onPressed: _scanning ? null : _scan,
                icon: _scanning
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.bluetooth_searching),
                label: Text(_scanning ? 'Memindaiâ€¦' : 'Pindai Perangkat BLE'),
              ),
            const SizedBox(height: 10),
            ..._results.map(
              (result) => KayuhCard(
                margin: const EdgeInsets.only(bottom: 8),
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.bluetooth),
                  title: Text(_deviceName(result.device)),
                  subtitle: Text(
                    '${result.device.remoteId.str} Â· ${result.rssi} dBm',
                  ),
                  trailing: TextButton(
                    onPressed: () => _connect(result.device),
                    child: const Text('Sambung'),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const SectionTitle(title: 'Pengaturan'),
            const SizedBox(height: 10),
            KayuhCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.monitor_weight_outlined),
                    title: const Text('Target & Berat Badan'),
                    subtitle: Text(
                      '${formatNumber(settings.dailyCalorieTarget)} kkal/hari Â· '
                      '${formatDecimal(settings.currentWeightKg)} kg â†’ '
                      '${formatDecimal(settings.targetWeightKg)} kg',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openTargetSettings,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.traffic_outlined),
                    title: const Text('Auto-pause'),
                    subtitle: const Text(
                      'Berhenti di lampu merah, waktu dan jarak ikut berhenti.',
                    ),
                    value: settings.autoPauseEnabled,
                    onChanged: (value) {
                      widget.onSettingsChanged(
                        settings.copyWith(autoPauseEnabled: value),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.shield_outlined),
                    title: const Text('Live tracking keselamatan'),
                    subtitle: Text(
                      settings.liveActive
                          ? 'Aktif untuk ${settings.liveRecipient} Â· ${settings.liveCode}'
                          : 'Bagikan posisi ke keluarga saat bergerak.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => LiveTrackingScreen(
                            settings: widget.settings,
                            onSettingsChanged: widget.onSettingsChanged,
                          ),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: Icon(
                      widget.isSenja
                          ? Icons.nightlight_outlined
                          : Icons.wb_sunny_outlined,
                    ),
                    title: const Text('Mode senja'),
                    subtitle: const Text(
                      'Tema redup lembut, tidak gelap pekat.',
                    ),
                    value: widget.isSenja,
                    onChanged: widget.onThemeChanged,
                  ),
                  const Divider(height: 1),
                  const ListTile(
                    leading: Icon(Icons.offline_bolt_outlined),
                    title: Text('Offline-first'),
                    subtitle: Text(
                      'Rekam rute, riwayat, rekor, dan statistik tetap jalan tanpa internet. Cuaca dan live tracking butuh internet.',
                    ),
                  ),
                  const Divider(height: 1),
                  const ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('Tentang Kayuh'),
                    subtitle: Text('Versi 1.1.0 Â· Dart / Flutter Â· Padang'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.explore_outlined),
                    title: const Text('Putar Ulang Tur Fitur'),
                    subtitle: const Text(
                      'Tampilkan kembali penunjuk fungsi menu aplikasi.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      widget.onSettingsChanged(
                        settings.copyWith(hasSeenGuide: false),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.logout, color: scheme.error),
                    title: Text(
                      'Keluar Akun',
                      style: TextStyle(
                        color: scheme.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text('Kembali ke halaman Masuk / Daftar'),
                    onTap: () {
                      widget.onSettingsChanged(
                        settings.copyWith(isLoggedIn: false),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
