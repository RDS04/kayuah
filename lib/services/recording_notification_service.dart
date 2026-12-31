import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Mengelola notifikasi foreground Android agar status perekaman rute
/// tetap tampil di bilah notifikasi dan layar kunci saat layar dimatikan,
/// lengkap dengan tombol aksi Jeda / Lanjutkan dan Hentikan.
class RecordingNotificationService {
  static const MethodChannel _channel =
      MethodChannel('com.kayuh.kayuh/notification');
  static const MethodChannel _trackingChannel =
      MethodChannel('com.kayuh.kayuh/tracking');

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static void setActionHandler(FutureOr<void> Function(String action) handler) {
    if (!_isAndroid) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onAction' && call.arguments is String) {
        await handler(call.arguments as String);
      }
    });
  }

  static Future<void> requestPermission() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('requestPermission');
    } catch (_) {}
  }

  static Future<void> requestIgnoreBatteryOptimization() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('requestIgnoreBatteryOptimization');
    } catch (_) {}
  }

  static Future<void> showOrUpdate({
    required String title,
    required String body,
    required bool isPaused,
  }) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('showOrUpdate', {
        'title': title,
        'body': body,
        'isPaused': isPaused,
      });
    } catch (_) {}
  }

  static Future<void> cancel() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('cancel');
    } catch (_) {}
  }

  static Future<void> startNativeTracking({
    required String title,
    required String body,
    required bool isPaused,
    bool clearBuffer = true,
  }) async {
    if (!_isAndroid) return;
    try {
      await _trackingChannel.invokeMethod<void>('start', {
        'title': title,
        'body': body,
        'isPaused': isPaused,
        'clearBuffer': clearBuffer,
      });
    } catch (_) {}
  }

  static Future<void> updateNativeTracking({
    required String title,
    required String body,
    required bool isPaused,
  }) async {
    if (!_isAndroid) return;
    try {
      await _trackingChannel.invokeMethod<void>('update', {
        'title': title,
        'body': body,
        'isPaused': isPaused,
      });
    } catch (_) {}
  }

  static Future<void> stopNativeTracking() async {
    if (!_isAndroid) return;
    try {
      await _trackingChannel.invokeMethod<void>('stop');
    } catch (_) {}
  }

  static Future<List<Map<String, dynamic>>> drainNativePoints() async {
    if (!_isAndroid) return const [];
    try {
      final raw = await _trackingChannel.invokeMethod<List<dynamic>>('drainPoints');
      if (raw == null || raw.isEmpty) return const [];
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
