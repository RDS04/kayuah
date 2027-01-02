import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../models/activity.dart';
import '../models/activity_mode.dart';
import '../services/app_update_service.dart';
import '../services/auth_service.dart';
import '../services/database_helper.dart';
import '../services/settings_service.dart';
import '../services/social_service.dart';
import '../services/voice_guide_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_widgets.dart';
import '../widgets/target_weight_sheet.dart';
import 'history_screen.dart';
import 'live_tracking_screen.dart';

part 'device_profile_data.dart';
part 'device_profile_sections.dart';
part 'device_profile_weekly.dart';
part 'device_profile_charts.dart';
part 'device_profile_settings.dart';

/// Layar Profil Kayuh.
///
/// Bagian atas mengikuti referensi profil aplikasi olahraga: strip foto,
/// identitas, mengikuti/pengikut, chip mode, statistik mingguan, dan
/// grafik garis 12 minggu yang titiknya bisa diketuk. Di bawahnya tetap
/// ada rekor pribadi, statistik bulanan/tahunan, alat ESP32-S3 (BLE),
/// dan pengaturan yang sudah ada sebelumnya.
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

  // --- State pengikut & mengikuti dari database MySQL (kayuah.user_follows) ---
  int _followers = 0;
  int _following = 0;
  ActivityMode _profileMode = ActivityMode.sepeda;
  int _selectedWeek = 11;
  List<_Person> _otherUsers = [];

  BluetoothAdapterState _adapterState = BluetoothAdapterState.unknown;
  List<ScanResult> _results = [];
  BluetoothDevice? _connected;
  bool _scanning = false;
  String? _message;

  StreamSubscription<BluetoothAdapterState>? _adapterSub;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BluetoothConnectionState>? _connectionSub;
  final VoiceGuideService _voice = VoiceGuideService();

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
    final data = await DatabaseHelper.instance.syncAndLoadActivities(
      baseUrl: widget.settings.apiBaseUrl,
      userId: widget.settings.userId,
    );
    if (!mounted) return;
    setState(() {
      _activities = data;
      _loadingActivities = false;
    });
    await _loadFollowData();
  }

  Future<void> _loadFollowData() async {
    if (widget.settings.userId <= 0) {
      if (!mounted) return;
      setState(() {
        _followers = 0;
        _following = 0;
        _otherUsers = [];
      });
      return;
    }

    final res = await const AuthService().fetchFollowProfile(
      baseUrl: widget.settings.apiBaseUrl,
      userId: widget.settings.userId,
    );
    if (!mounted || res == null) return;

    final rawUsers = (res['users'] as List?) ?? const [];
    setState(() {
      _following = (res['followingCount'] as num?)?.toInt() ?? 0;
      _followers = (res['followersCount'] as num?)?.toInt() ?? 0;
      _otherUsers = rawUsers.map((raw) {
        final m = Map<String, dynamic>.from(raw as Map);
        final actCount = (m['activitiesCount'] as num?)?.toInt() ?? 0;
        final folCount = (m['followersCount'] as num?)?.toInt() ?? 0;
        return _Person(
          (m['id'] as num?)?.toInt() ?? 0,
          (m['name'] as String?) ?? 'Pengguna',
          '$actCount aktivitas · $folCount pengikut',
          activitiesCount: actCount,
          following: m['isFollowing'] == true,
        );
      }).toList();
    });
  }

  @override
  void dispose() {
    _adapterSub?.cancel();
    _scanSub?.cancel();
    _connectionSub?.cancel();
    FlutterBluePlus.stopScan();
    _voice.stop();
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

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _shareProfile() async {
    await Share.share(
      'Profil Kayuh saya di Padang — '
      '${_activities.length} aktivitas tersimpan, '
      '${formatNumber(_followers)} pengikut (data contoh).',
      subject: 'Profil Kayuh',
    );
  }

  void _updateState(VoidCallback fn) => setState(fn);

  List<_WeekStat> get _weekly {
    return List.generate(12, (index) {
      final start = _weekStart(index);
      final end = start.add(const Duration(days: 7));
      var distKm = 0.0;
      var totalSeconds = 0;
      var elevMeters = 0.0;
      for (final a in _activities) {
        if (a.isExample || a.mode != _profileMode) continue;
        if (!a.startTime.isBefore(start) && a.startTime.isBefore(end)) {
          distKm += a.distanceMeters / 1000.0;
          totalSeconds += a.durationSeconds;
          elevMeters += a.elevationGainMeters;
        }
      }
      return _WeekStat(distKm, (totalSeconds / 60).round(), elevMeters.round());
    });
  }

  DateTime _weekStart(int index) {
    final monday = mondayOf(DateTime.now());
    return monday.subtract(Duration(days: (11 - index) * 7));
  }

  String _weekRangeLabel(int index) {
    final start = _weekStart(index);
    final end = start.add(const Duration(days: 6));
    if (start.month == end.month) {
      return '${start.day} - ${end.day} ${monthNames[start.month - 1]}';
    }
    return '${start.day} ${monthShortNames[start.month - 1]} - '
        '${end.day} ${monthShortNames[end.month - 1]}';
  }

  String _formatWeekTime(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h > 0) return '${h}j ${m}m';
    return '${m}m';
  }

  IconData _modeIcon(ActivityMode mode) => switch (mode) {
        ActivityMode.sepeda => Icons.directions_bike,
        ActivityMode.lari => Icons.directions_run,
        ActivityMode.jalan => Icons.directions_walk,
        ActivityMode.motor => Icons.two_wheeler,
        ActivityMode.mobil => Icons.directions_car,
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bluetoothOn = _adapterState == BluetoothAdapterState.on;
    final settings = widget.settings;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: AppColors.signOrange,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
        ),
        title: const Text(
          'Profil',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Bagikan profil',
            onPressed: _shareProfile,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: 'Menu profil',
            onSelected: (value) {
              switch (value) {
                case 'edit':
                  _snack(
                    'Edit profil belum tersambung akun server; '
                    'nama dan bio masih contoh.',
                  );
                case 'share':
                  _shareProfile();
                case 'settings':
                  _openTargetSettings();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit profil')),
              PopupMenuItem(value: 'share', child: Text('Bagikan')),
              PopupMenuItem(value: 'settings', child: Text('Pengaturan')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          _profileHeader(),
          const SizedBox(height: 18),
          _modeChips(),
          _weeklySection(),
          const SizedBox(height: 10),
          Divider(height: 1, color: scheme.outlineVariant),
          _activitiesRow(),
          Divider(height: 1, color: scheme.outlineVariant),
          _sectionHeader(
            'Rekor pribadi',
            subtitle: 'Dihitung dari database aktivitas di HP ini.',
          ),
          _recordsPanel(),
          _sectionHeader(
            'Statistik jarak',
            subtitle: 'Per bulan dan per tahun dari aktivitas asli. '
                'Ketuk batang untuk detail.',
          ),
          _chartsPanel(),
          _sectionHeader(
            'JEJAK by Kayuah (Bluetooth BLE)',
            subtitle:
                'Pindai dan sambungkan alat perekam rute untuk sinkronisasi.',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              bluetoothOn
                  ? 'Bluetooth aktif. Nyalakan JEJAK by Kayuah, lalu pindai perangkatnya.'
                  : 'Bluetooth belum aktif. Nyalakan Bluetooth untuk menyambungkan JEJAK by Kayuah.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 12),
          if (_message != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MaterialBanner(
                content: Text(_message!),
                actions: [
                  TextButton(
                    onPressed: () => setState(() => _message = null),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _connected != null
                ? _panel(
                    margin: EdgeInsets.zero,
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
                : FilledButton.icon(
                    onPressed: _scanning ? null : _scan,
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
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
                    label: Text(
                      _scanning ? 'Memindai…' : 'Pindai Perangkat BLE',
                    ),
                  ),
          ),
          const SizedBox(height: 10),
          ..._results.map(
            (result) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: _panel(
                margin: EdgeInsets.zero,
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
          ),
          _sectionHeader('Pengaturan'),
          _settingsPanel(settings),
        ],
      ),
    );
  }
}
