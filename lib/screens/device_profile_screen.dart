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
import 'feature_guide_screen.dart';
import 'live_tracking_screen.dart';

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
                              ? '${settings.userEmail} · ${_activities.length} aktivitas'
                              : settings.birthDate != null
                                  ? 'Lahir ${formatDate(settings.birthDate!)} · ${_activities.length} aktivitas'
                                  : 'Profil lokal · ${_activities.length} aktivitas tersimpan di HP ini',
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
                            '${formatDecimal(settings.currentWeightKg)} kg → '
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
                  subtitle: const Text('Tersambung · siap sinkron rute'),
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
                label: Text(_scanning ? 'Memindai…' : 'Pindai Perangkat BLE'),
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
                    '${result.device.remoteId.str} · ${result.rssi} dBm',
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
                      '${formatNumber(settings.dailyCalorieTarget)} kkal/hari · '
                      '${formatDecimal(settings.currentWeightKg)} kg → '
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
                          ? 'Aktif untuk ${settings.liveRecipient} · ${settings.liveCode}'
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
                    subtitle: Text('Versi 1.1.0 · Dart / Flutter · Padang'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.menu_book_outlined),
                    title: const Text('Panduan Fitur Kayuh'),
                    subtitle: const Text(
                      'Lihat langkah-langkah menggunakan semua fitur aplikasi.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => FeatureGuideScreen(
                            onDone: () => Navigator.of(context).pop(),
                          ),
                        ),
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

  Widget _recordsCard() {
    final activities =
        _activities.where((a) => a.mode == _recordMode).toList();
    ActivityModel? longest;
    ActivityModel? longestTime;
    ActivityModel? highest;
    ActivityModel? fastest;
    for (final activity in activities) {
      if (longest == null ||
          activity.distanceMeters > longest.distanceMeters) {
        longest = activity;
      }
      if (longestTime == null ||
          activity.durationSeconds > longestTime.durationSeconds) {
        longestTime = activity;
      }
      if (highest == null ||
          activity.elevationGainMeters > highest.elevationGainMeters) {
        highest = activity;
      }
      if (fastest == null || activity.maxSpeedKmh > fastest.maxSpeedKmh) {
        fastest = activity;
      }
    }

    return KayuhCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(
            title: 'Rekor pribadi',
            subtitle: 'Dihitung dari database aktivitas di HP ini.',
          ),
          const SizedBox(height: 12),
          ModePicker(
            selected: _recordMode,
            compact: true,
            onChanged: (mode) => setState(() => _recordMode = mode),
          ),
          const SizedBox(height: 14),
          if (_loadingActivities)
            const Center(child: CircularProgressIndicator())
          else if (activities.isEmpty)
            Text('Belum ada rekor ${_recordMode.label.toLowerCase()}.')
          else
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.55,
              children: [
                _recordTile(
                  Icons.route,
                  'Terjauh',
                  formatDistance(longest!.distanceMeters),
                  longest.title,
                ),
                _recordTile(
                  Icons.timer_outlined,
                  'Terlama',
                  formatDuration(longestTime!.durationSeconds),
                  longestTime.title,
                ),
                _recordTile(
                  Icons.terrain_outlined,
                  'Elevasi tertinggi',
                  '${highest!.elevationGainMeters.toStringAsFixed(0)} m',
                  highest.title,
                ),
                _recordTile(
                  Icons.bolt_outlined,
                  'Tercepat',
                  formatSpeed(fastest!.maxSpeedKmh),
                  fastest.title,
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _recordTile(
    IconData icon,
    String label,
    String value,
    String subtitle,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.signOrange.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.signOrange.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.signOrange, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _chartsCard() {
    final now = DateTime.now();
    final monthly = List<double>.filled(12, 0);
    final years = [now.year - 3, now.year - 2, now.year - 1, now.year];
    final yearly = {for (final year in years) year: 0.0};

    for (final activity in _activities) {
      if (activity.mode != _chartMode) continue;
      if (activity.startTime.year == now.year) {
        monthly[activity.startTime.month - 1] +=
            activity.distanceMeters / 1000;
      }
      if (yearly.containsKey(activity.startTime.year)) {
        yearly[activity.startTime.year] =
            yearly[activity.startTime.year]! + activity.distanceMeters / 1000;
      }
    }

    final selectedMonth = _selectedMonth ?? now.month - 1;
    final selectedYear = _selectedYear ?? now.year;

    return KayuhCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            title: 'Statistik jarak',
            subtitle:
                'Grafik ${_chartMode.label.toLowerCase()} per bulan ${now.year} dan per tahun. Ketuk batang untuk detail.',
          ),
          const SizedBox(height: 12),
          ModePicker(
            selected: _chartMode,
            compact: true,
            onChanged: (mode) {
              setState(() {
                _chartMode = mode;
                _selectedMonth = null;
                _selectedYear = null;
              });
            },
          ),
          const SizedBox(height: 18),
          Text(
            'Per bulan · ${now.year}',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          _barChart(
            values: monthly,
            labels: monthShortNames,
            selectedIndex: selectedMonth,
            onSelected: (index) => setState(() => _selectedMonth = index),
          ),
          const SizedBox(height: 8),
          Text(
            '${monthNames[selectedMonth]} ${now.year}: '
            '${formatDecimal(monthly[selectedMonth])} km',
            style: const TextStyle(
              color: AppColors.signOrange,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Per tahun',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          _barChart(
            values: years.map((year) => yearly[year] ?? 0).toList(),
            labels: years.map((year) => '$year').toList(),
            selectedIndex: years.indexOf(selectedYear),
            onSelected: (index) {
              setState(() => _selectedYear = years[index]);
            },
          ),
          const SizedBox(height: 8),
          Text(
            'Tahun $selectedYear: '
            '${formatDecimal(yearly[selectedYear] ?? 0)} km',
            style: const TextStyle(
              color: AppColors.forest,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _barChart({
    required List<double> values,
    required List<String> labels,
    required int selectedIndex,
    required ValueChanged<int> onSelected,
  }) {
    final maxValue = values.fold<double>(0, math.max);
    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: InkWell(
                onTap: () => onSelected(i),
                borderRadius: BorderRadius.circular(10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      values[i] <= 0
                          ? ''
                          : formatDecimal(values[i], digits: 0),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: i == selectedIndex
                            ? AppColors.signOrange
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: values.length > 6 ? 16 : 34,
                      height: maxValue <= 0
                          ? 5
                          : 8 + (values[i] / maxValue) * 92,
                      decoration: BoxDecoration(
                        color: i == selectedIndex
                            ? AppColors.signOrange
                            : AppColors.forest.withValues(alpha: 0.55),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      labels[i],
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: values.length > 6 ? 10 : 12,
                        fontWeight: i == selectedIndex
                            ? FontWeight.w900
                            : FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
