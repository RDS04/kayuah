import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BackgroundStepStats {
  final int steps;
  final double calories;
  final double minutes;

  const BackgroundStepStats({
    this.steps = 0,
    this.calories = 0,
    this.minutes = 0,
  });
}

/// Penghubung layanan penghitung langkah & kalori latar belakang Android
/// (`KayuhStepMonitorService`) agar tetap terhitung walau aplikasi tidak dibuka,
/// dengan baseline terpisah per akun pengguna (`userId`).
class StepMonitorService {
  StepMonitorService._();
  static final StepMonitorService instance = StepMonitorService._();

  static const MethodChannel _channel = MethodChannel('com.kayuh.kayuh/steps');

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> startMonitor() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('startStepMonitor');
    } catch (_) {}
  }

  Future<BackgroundStepStats> fetchTodayStats({int userId = 0}) async {
    if (!_isAndroid || userId <= 0) return const BackgroundStepStats();
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getTodayStepStats',
      );
      if (raw == null) return const BackgroundStepStats();

      final rawSteps = (raw['steps'] as num?)?.toInt() ?? 0;
      final rawCalories = (raw['calories'] as num?)?.toDouble() ?? 0.0;
      final rawMinutes = (raw['minutes'] as num?)?.toDouble() ?? 0.0;

      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final dayKey = '${now.year}-${now.month}-${now.day}';
      final basePrefix = 'step_base_u${userId}_$dayKey';

      if (!prefs.containsKey('${basePrefix}_steps')) {
        await prefs.setInt('${basePrefix}_steps', rawSteps);
        await prefs.setDouble('${basePrefix}_cal', rawCalories);
        await prefs.setDouble('${basePrefix}_min', rawMinutes);
        return const BackgroundStepStats();
      }

      var baseSteps = prefs.getInt('${basePrefix}_steps') ?? 0;
      var baseCal = prefs.getDouble('${basePrefix}_cal') ?? 0.0;
      var baseMin = prefs.getDouble('${basePrefix}_min') ?? 0.0;

      if (rawSteps < baseSteps) {
        baseSteps = 0;
        baseCal = 0.0;
        baseMin = 0.0;
        await prefs.setInt('${basePrefix}_steps', 0);
        await prefs.setDouble('${basePrefix}_cal', 0.0);
        await prefs.setDouble('${basePrefix}_min', 0.0);
      }

      return BackgroundStepStats(
        steps: (rawSteps - baseSteps).clamp(0, 9999999),
        calories: (rawCalories - baseCal).clamp(0.0, 999999.0),
        minutes: (rawMinutes - baseMin).clamp(0.0, 999999.0),
      );
    } catch (_) {
      return const BackgroundStepStats();
    }
  }
}
