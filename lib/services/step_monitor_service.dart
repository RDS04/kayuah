import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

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
/// (`KayuhStepMonitorService`) agar tetap terhitung walau aplikasi tidak dibuka.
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

  Future<BackgroundStepStats> fetchTodayStats() async {
    if (!_isAndroid) return const BackgroundStepStats();
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getTodayStepStats',
      );
      if (raw == null) return const BackgroundStepStats();
      return BackgroundStepStats(
        steps: (raw['steps'] as num?)?.toInt() ?? 0,
        calories: (raw['calories'] as num?)?.toDouble() ?? 0.0,
        minutes: (raw['minutes'] as num?)?.toDouble() ?? 0.0,
      );
    } catch (_) {
      return const BackgroundStepStats();
    }
  }
}
