import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Mengelola notifikasi foreground Android agar status perekaman rute
/// tetap tampil di bilah notifikasi dan layar kunci saat layar dimatikan,
/// lengkap dengan tombol aksi Jeda / Lanjutkan dan Hentikan.
class RecordingNotificationService {
  static const MethodChannel _channel =
      MethodChannel('com.kayuh.kayuh/notification');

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
}
