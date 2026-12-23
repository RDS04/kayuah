/// Library Flutter **Kayuh** — perekam rute aktivitas offline-first
/// (sepeda, lari, jalan, motor, mobil) dengan dukungan GPS, peta `flutter_map`,
/// penyimpanan SQLite, cuaca Open-Meteo, suara pemandu TTS, dan BLE ESP32-S3.
///
/// Contoh penggunaan sebagai library di proyek lain:
/// ```dart
/// import 'package:kayuh/kayuh.dart';
/// ```
library kayuh;

// App Shell
export 'main.dart' show KayuhApp, MainShell;

// Models
export 'models/activity.dart';
export 'models/activity_mode.dart';

// Services
export 'services/auth_service.dart';
export 'services/database_helper.dart';
export 'services/recording_controller.dart';
export 'services/settings_service.dart';
export 'services/voice_guide_service.dart';
export 'services/weather_service.dart';

// Theme
export 'theme/app_theme.dart';

// Utils
export 'utils/formatters.dart';

// Widgets
export 'widgets/kayuh_widgets.dart';
export 'widgets/stat_tile.dart';
export 'widgets/target_weight_sheet.dart';

// Screens
export 'screens/activity_detail_screen.dart';
export 'screens/auth_screen.dart';
export 'screens/device_profile_screen.dart';
export 'screens/feature_guide_screen.dart';
export 'screens/history_screen.dart';
export 'screens/home_screen.dart';
export 'screens/live_tracking_screen.dart';
export 'screens/offline_map_screen.dart';
export 'screens/onboarding_screen.dart';
export 'screens/record_screen.dart';
export 'screens/share_studio_screen.dart';
export 'screens/splash_screen.dart';
