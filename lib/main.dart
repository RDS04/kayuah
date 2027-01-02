import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/activity_mode.dart';
import 'screens/auth_screen.dart';
import 'screens/device_profile_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/offline_map_screen.dart';
import 'screens/record_screen.dart';
import 'screens/splash_screen.dart';
import 'services/database_helper.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';
import 'widgets/kayuh_widgets.dart';

part 'widgets/main_shell_chrome.dart';

void main() {
  runApp(const KayuhApp());
}

class KayuhApp extends StatefulWidget {
  const KayuhApp({super.key});

  @override
  State<KayuhApp> createState() => _KayuhAppState();
}

class _KayuhAppState extends State<KayuhApp> {
  bool _isSenja = false;
  bool _splashDone = false;
  AppSettings? _settings;

  @override
  void initState() {
    super.initState();
    _loadInitialState();
  }

  Future<void> _loadInitialState() async {
    final prefs = await SharedPreferences.getInstance();
    final settings = await const SettingsService().load();
    if (!mounted) return;
    DatabaseHelper.instance.activeUserId = settings.userId;
    setState(() {
      // Migrasi dari kunci lama `isDark`; bawaan baru adalah Pagi cerah.
      _isSenja = prefs.getBool('modeSenja') ?? prefs.getBool('isDark') ?? false;
      _settings = settings;
    });
  }

  Future<void> _setSenja(bool value) async {
    setState(() => _isSenja = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('modeSenja', value);
  }

  Future<void> _setSettings(AppSettings settings) async {
    DatabaseHelper.instance.activeUserId = settings.userId;
    setState(() => _settings = settings);
    await const SettingsService().save(settings);
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settings;
    return MaterialApp(
      title: 'Kayuah',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _isSenja ? ThemeMode.dark : ThemeMode.light,
      home: !_splashDone
          ? KayuahSplash(
              onFinished: () {
                if (mounted) setState(() => _splashDone = true);
              },
            )
          : settings == null
              ? const Scaffold(
                  body: KayuhBackground(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              : !settings.isLoggedIn
                  ? AuthScreen(
                      settings: settings,
                      onAuthenticated: _setSettings,
                    )
                  : MainShell(
                      key: ValueKey(settings.userId),
                      isSenja: _isSenja,
                  onThemeChanged: _setSenja,
                  settings: settings,
                  onSettingsChanged: _setSettings,
                ),
    );
  }
}

class MainShell extends StatefulWidget {
  final bool isSenja;
  final ValueChanged<bool> onThemeChanged;
  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;

  const MainShell({
    super.key,
    required this.isSenja,
    required this.onThemeChanged,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  int _tourStep = 0;
  ActivityMode _mode = ActivityMode.sepeda;
  final _homeKey = GlobalKey<HomeScreenState>();
  final _historyKey = GlobalKey<HistoryScreenState>();
  final _profileKey = GlobalKey<DeviceProfileScreenState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureLocationAndGpsOnStartup();
    });
  }

  Future<void> _ensureLocationAndGpsOnStartup() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (!mounted) return;
      if (permission == LocationPermission.deniedForever) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            icon: const Icon(Icons.location_off_outlined),
            title: const Text('Izin Lokasi Diperlukan'),
            content: const Text(
              'Kayuah membutuhkan izin lokasi untuk menampilkan posisi Anda di peta dan merekam rute. Aktifkan izin lokasi di Pengaturan aplikasi.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Nanti'),
              ),
              FilledButton(
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await Geolocator.openAppSettings();
                },
                child: const Text('Buka Pengaturan'),
              ),
            ],
          ),
        );
        return;
      }

      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!mounted) return;
      if (!serviceEnabled) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            icon: const Icon(Icons.gps_off_outlined),
            title: const Text('Aktifkan Lokasi & GPS'),
            content: const Text(
              'Layanan GPS pada perangkat Anda belum aktif. Aktifkan GPS agar posisi Anda muncul akurat di peta dan perekaman rute berjalan lancar.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Nanti'),
              ),
              FilledButton(
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await Geolocator.openLocationSettings();
                },
                child: const Text('Aktifkan GPS'),
              ),
            ],
          ),
        );
      }
    } catch (_) {
      // Abaikan jika platform (mis. desktop/web tanpa dukungan) melempar error.
    }
  }

  void _select(int index) {
    setState(() => _index = index);
    if (index == 0) _homeKey.currentState?.reload();
    if (index == 2) _historyKey.currentState?.reload();
    if (index == 4) _profileKey.currentState?.reload();
  }

  void _reloadDataScreens() {
    _homeKey.currentState?.reload();
    _historyKey.currentState?.reload();
    _profileKey.currentState?.reload();
  }

  void _finishTour() {
    setState(() => _tourStep = 0);
    _select(0);
    widget.onSettingsChanged(widget.settings.copyWith(hasSeenGuide: true));
  }

  void _goToTourStep(int step) {
    const tabMap = [0, 0, 2, 3, 4];
    setState(() => _tourStep = step);
    _select(tabMap[step]);
  }

  @override
  Widget build(BuildContext context) {
    final showTour = !widget.settings.hasSeenGuide;
    final screens = [
      HomeScreen(
        key: _homeKey,
        mode: _mode,
        onModeChanged: (mode) => setState(() => _mode = mode),
        settings: widget.settings,
        onSettingsChanged: widget.onSettingsChanged,
        onStartRecording: () => _select(1),
      ),
      RecordScreen(
        mode: _mode,
        onModeChanged: (mode) => setState(() => _mode = mode),
        settings: widget.settings,
        onSettingsChanged: widget.onSettingsChanged,
        onSaved: _reloadDataScreens,
      ),
      HistoryScreen(
        key: _historyKey,
        settings: widget.settings,
      ),
      OfflineMapScreen(settings: widget.settings),
      DeviceProfileScreen(
        key: _profileKey,
        isSenja: widget.isSenja,
        onThemeChanged: widget.onThemeChanged,
        settings: widget.settings,
        onSettingsChanged: widget.onSettingsChanged,
      ),
    ];

    final scaffold = Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: _KayuhBottomBar(
        selectedIndex: _index,
        onSelected: _select,
      ),
    );

    if (!showTour) return scaffold;

    return Stack(
      children: [
        scaffold,
        Positioned.fill(
          child: _CoachTourOverlay(
            step: _tourStep,
            onNext: () {
              if (_tourStep >= 4) {
                _finishTour();
              } else {
                _goToTourStep(_tourStep + 1);
              }
            },
            onPrev: _tourStep > 0
                ? () => _goToTourStep(_tourStep - 1)
                : null,
            onSkip: _finishTour,
          ),
        ),
      ],
    );
  }
}
