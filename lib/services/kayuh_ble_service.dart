import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

enum KayuhBleStatus { disconnected, scanning, connecting, connected }

/// Layanan BLE nyata untuk menghubungkan aplikasi Kayuh ke perangkat
/// Arduino UNO R4 WiFi (`Kayuh-R4`) atau ESP32-S3 yang memakai UUID Kayuh.
class KayuhBleService extends ChangeNotifier {
  KayuhBleService._();
  static final KayuhBleService instance = KayuhBleService._();

  static const String serviceUuid = '19b10000-e8f2-537e-4f6c-d104768a1214';
  static const String telemetryUuid = '19b10001-e8f2-537e-4f6c-d104768a1214';
  static const String commandUuid = '19b10002-e8f2-537e-4f6c-d104768a1214';
  static const MethodChannel _bleChannel = MethodChannel('com.kayuh.kayuh/ble');

  KayuhBleStatus status = KayuhBleStatus.disconnected;
  String? errorMessage;
  String deviceName = 'Kayuh-R4';

  int? batteryPercent;
  int? rssiDbm;
  int satellites = 0;
  double? lat;
  double? lng;
  double speedKmh = 0;
  int deviceRecState = 0; // 0=idle, 1=recording, 2=paused
  DateTime? connectedAt;

  BluetoothDevice? _device;
  BluetoothCharacteristic? _telemetryChar;
  BluetoothCharacteristic? _commandChar;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BluetoothConnectionState>? _connSub;
  StreamSubscription<List<int>>? _notifySub;
  Timer? _rssiTimer;

  bool get isConnected => status == KayuhBleStatus.connected;
  bool get isBusy =>
      status == KayuhBleStatus.scanning || status == KayuhBleStatus.connecting;

  Future<void> connectToKayuh() async {
    if (isBusy || isConnected) return;
    errorMessage = null;

    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final perm =
            await _bleChannel.invokeMethod<String>('ensureBluetoothReady');
        if (perm == 'PERMISSION_DENIED') {
          errorMessage =
              'Izin Bluetooth ditolak. Izinkan Bluetooth / Perangkat Terdekat untuk menghubungkan Kayuh-R4.';
          notifyListeners();
          return;
        }
        if (perm == 'BT_OFF') {
          errorMessage =
              'Bluetooth belum dinyalakan. Aktifkan Bluetooth lalu ketuk Hubungkan lagi.';
          notifyListeners();
          return;
        }
        if (perm == 'NO_BLUETOOTH') {
          errorMessage = 'Perangkat ini tidak mendukung Bluetooth.';
          notifyListeners();
          return;
        }
      } else {
        final adapterState = await FlutterBluePlus.adapterState.first.timeout(
          const Duration(seconds: 3),
          onTimeout: () => BluetoothAdapterState.unknown,
        );
        if (adapterState != BluetoothAdapterState.on) {
          errorMessage = 'Bluetooth belum aktif.';
          notifyListeners();
          return;
        }
      }

      status = KayuhBleStatus.scanning;
      notifyListeners();

      BluetoothDevice? target;
      try {
        final system = await FlutterBluePlus.systemDevices([Guid(serviceUuid)]);
        if (system.isNotEmpty) target = system.first;
      } catch (_) {}

      if (target == null) {
        final completer = Completer<BluetoothDevice?>();

        await _scanSub?.cancel();
        _scanSub = FlutterBluePlus.scanResults.listen((results) {
          for (final r in results) {
            final name = r.device.platformName.trim();
            final advName = r.advertisementData.advName.trim();
            final hasService = r.advertisementData.serviceUuids.any(
              (u) => u.str.toLowerCase() == serviceUuid,
            );
            if (hasService ||
                name.toLowerCase().contains('kayuh') ||
                advName.toLowerCase().contains('kayuh')) {
              rssiDbm = r.rssi;
              if (!completer.isCompleted) completer.complete(r.device);
              break;
            }
          }
        });

        await FlutterBluePlus.startScan(timeout: const Duration(seconds: 8));
        target = await completer.future.timeout(
          const Duration(seconds: 8),
          onTimeout: () => null,
        );
        await FlutterBluePlus.stopScan();
        await _scanSub?.cancel();
        _scanSub = null;
      }

      if (target == null) {
        status = KayuhBleStatus.disconnected;
        errorMessage =
            'Perangkat JEJAK by Kayuah tidak ditemukan. Pastikan alat menyala dan dekat HP.';
        notifyListeners();
        return;
      }

      await _connectDevice(target);
    } catch (e) {
      status = KayuhBleStatus.disconnected;
      errorMessage = 'Gagal menghubungkan Bluetooth: $e';
      notifyListeners();
    }
  }

  Future<void> _connectDevice(BluetoothDevice device) async {
    status = KayuhBleStatus.connecting;
    deviceName =
        device.platformName.trim().isNotEmpty ? device.platformName : 'Kayuh-R4';
    notifyListeners();

    await device.connect(timeout: const Duration(seconds: 12));
    _device = device;

    await _connSub?.cancel();
    _connSub = device.connectionState.listen((state) {
      if (state == BluetoothConnectionState.disconnected) {
        _cleanupConnection(clearError: false);
      }
    });

    final services = await device.discoverServices();
    _telemetryChar = null;
    _commandChar = null;

    for (final s in services) {
      if (s.uuid.str.toLowerCase() != serviceUuid) continue;
      for (final c in s.characteristics) {
        final id = c.uuid.str.toLowerCase();
        if (id == telemetryUuid) _telemetryChar = c;
        if (id == commandUuid) _commandChar = c;
      }
    }

    if (_telemetryChar != null) {
      await _telemetryChar!.setNotifyValue(true);
      await _notifySub?.cancel();
      _notifySub = _telemetryChar!.onValueReceived.listen(_onTelemetryBytes);
      try {
        final initial = await _telemetryChar!.read();
        _onTelemetryBytes(initial);
      } catch (_) {}
    }

    _rssiTimer?.cancel();
    _rssiTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      try {
        if (_device != null && isConnected) {
          rssiDbm = await _device!.readRssi();
          notifyListeners();
        }
      } catch (_) {}
    });

    status = KayuhBleStatus.connected;
    connectedAt = DateTime.now();
    errorMessage = null;
    notifyListeners();
  }

  void _onTelemetryBytes(List<int> bytes) {
    if (bytes.isEmpty) return;
    try {
      final text = utf8.decode(bytes).trim();
      final decoded = jsonDecode(text);
      if (decoded is! Map) return;
      if (decoded['bat'] is num) {
        batteryPercent = (decoded['bat'] as num).toInt();
      }
      if (decoded['lat'] is num) lat = (decoded['lat'] as num).toDouble();
      if (decoded['lng'] is num) lng = (decoded['lng'] as num).toDouble();
      if (decoded['spd'] is num) speedKmh = (decoded['spd'] as num).toDouble();
      if (decoded['sats'] is num) {
        satellites = (decoded['sats'] as num).toInt();
      }
      if (decoded['rec'] is num) {
        deviceRecState = (decoded['rec'] as num).toInt();
      }
      notifyListeners();
    } catch (_) {
      // Abaikan paket JSON yang terpotong.
    }
  }

  Future<void> sendCommand(String command) async {
    final c = _commandChar;
    if (c == null || !isConnected) return;
    try {
      await c.write(utf8.encode(command), withoutResponse: false);
    } catch (e) {
      errorMessage = 'Gagal kirim perintah ($command): $e';
      notifyListeners();
    }
  }

  Future<void> disconnect() async {
    final d = _device;
    _cleanupConnection(clearError: true);
    if (d != null) {
      try {
        await d.disconnect();
      } catch (_) {}
    }
  }

  void _cleanupConnection({required bool clearError}) {
    _rssiTimer?.cancel();
    _rssiTimer = null;
    _notifySub?.cancel();
    _notifySub = null;
    _connSub?.cancel();
    _connSub = null;
    _telemetryChar = null;
    _commandChar = null;
    _device = null;
    status = KayuhBleStatus.disconnected;
    batteryPercent = null;
    rssiDbm = null;
    satellites = 0;
    deviceRecState = 0;
    if (clearError) errorMessage = null;
    notifyListeners();
  }
}
