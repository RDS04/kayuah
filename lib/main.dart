import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/activity_mode.dart';
import 'screens/auth_screen.dart';
import 'screens/device_profile_screen.dart';
import 'screens/feature_guide_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/offline_map_screen.dart';
import 'screens/record_screen.dart';
import 'screens/splash_screen.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';
import 'widgets/kayuh_widgets.dart';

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
    setState(() => _settings = settings);
    await const SettingsService().save(settings);
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settings;
    return MaterialApp(
      title: 'Kayuh',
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
                  : !settings.hasSeenGuide
                      ? FeatureGuideScreen(
                          onDone: () => _setSettings(
                            settings.copyWith(hasSeenGuide: true),
                          ),
                        )
                      : MainShell(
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
              'Kayuh membutuhkan izin lokasi untuk menampilkan posisi Anda di peta dan merekam rute. Aktifkan izin lokasi di Pengaturan aplikasi.',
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

  @override
  Widget build(BuildContext context) {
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
      const OfflineMapScreen(),
      DeviceProfileScreen(
        key: _profileKey,
        isSenja: widget.isSenja,
        onThemeChanged: widget.onThemeChanged,
        settings: widget.settings,
        onSettingsChanged: widget.onSettingsChanged,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: _KayuhBottomBar(
        selectedIndex: _index,
        onSelected: _select,
      ),
    );
  }
}

class _KayuhBottomBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _KayuhBottomBar({
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = dark ? scheme.surface : Colors.white;
    final inactiveColor = scheme.onSurfaceVariant;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          top: BorderSide(
            color: scheme.outline,
            width: 1.4,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.28 : 0.08),
            blurRadius: 6,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _NavBarItem(
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_outlined,
                      label: 'Beranda',
                      selected: selectedIndex == 0,
                      inactiveColor: inactiveColor,
                      onTap: () => onSelected(0),
                    ),
                  ),
                  Expanded(
                    child: _NavBarItem(
                      icon: Icons.sort,
                      activeIcon: Icons.sort,
                      label: 'Riwayat',
                      selected: selectedIndex == 2,
                      inactiveColor: inactiveColor,
                      onTap: () => onSelected(2),
                    ),
                  ),
                  const SizedBox(width: 76),
                  Expanded(
                    child: _NavBarItem(
                      icon: Icons.map_outlined,
                      activeIcon: Icons.map_outlined,
                      label: 'Peta',
                      selected: selectedIndex == 3,
                      inactiveColor: inactiveColor,
                      onTap: () => onSelected(3),
                    ),
                  ),
                  Expanded(
                    child: _NavBarItem(
                      icon: Icons.person_outline,
                      activeIcon: Icons.person_outline,
                      label: 'Profil',
                      selected: selectedIndex == 4,
                      inactiveColor: inactiveColor,
                      onTap: () => onSelected(4),
                    ),
                  ),
                ],
              ),
              Positioned(
                top: -10,
                child: Material(
                  color: AppColors.signOrange,
                  shape: const CircleBorder(),
                  elevation: selectedIndex == 1 ? 8 : 5,
                  shadowColor: AppColors.signOrange.withValues(alpha: 0.45),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => onSelected(1),
                    child: Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selectedIndex == 1
                              ? Colors.white.withValues(alpha: 0.85)
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.directions_bike,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.signOrange : inactiveColor;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? activeIcon : icon,
              color: color,
              size: 25,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
