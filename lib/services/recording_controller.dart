import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity.dart';
import '../models/activity_mode.dart';
import '../utils/formatters.dart';
import 'recording_notification_service.dart';
part 'recording_gps_logic.dart';
part 'recording_session_storage.dart';

enum RecordingState { idle, recording, paused, autoPaused }

class Lap {
  final int number;
  final double distanceMeters;
  final int durationSeconds;
  const Lap(this.number, this.distanceMeters, this.durationSeconds);
}

/// Logika perekaman GPS Kayuh.
///
/// Waktu dan jarak hanya bertambah saat benar-benar bergerak. Auto-pause
/// aktif bila kecepatan bertahan di bawah 1 km/jam beberapa detik, lalu
/// perekaman lanjut sendiri saat posisi/kecepatan menunjukkan bergerak.
class RecordingController extends ChangeNotifier {
  RecordingState state = RecordingState.idle;
  ActivityMode mode = ActivityMode.sepeda;

  bool autoPauseEnabled = true;
  bool voiceEnabled = true;
  int voiceIntervalMeters = 1000;
  double weightKg = 70;

  /// Dipanggil layar Rekam untuk TTS + gelembung pengumuman.
  void Function(String message)? onVoiceAnnouncement;

  /// Dipanggil saat tombol Hentikan pada notifikasi ditekan.
  Future<void> Function()? onStopFromNotification;

  final List<TrackPoint> points = [];
  final List<Lap> laps = [];

  int elapsedSeconds = 0;
  int stoppedSeconds = 0;
  double distanceMeters = 0;
  double currentSpeedKmh = 0;
  double maxSpeedKmh = 0;
  double elevationGainMeters = 0;
  double? gpsAccuracyMeters;
  double? headingDegrees;
  Position? currentPosition;
  String? errorMessage;
  String? lastAnnouncement;

  DateTime? _startTime;
  DateTime? _lastMovementAt;
  DateTime? _lastClockTickAt;
  Timer? _timer;
  StreamSubscription<Position>? _positionSub;
  Position? _lastPosition;
  Position? _autoPausePosition;

  /// True bila ada titik rute yang dicatat selama auto-pause berjalan,
  /// supaya jarak dari posisi awal pause tidak dihitung lagi saat lanjut.
  bool _recordedPointDuringAutoPause = false;
  double _lapStartDistance = 0;
  int _lapStartSeconds = 0;
  double _nextVoiceAtMeters = 1000;

  String get sportType => mode.label;
  bool get isActive => state != RecordingState.idle;
  bool get isMoving => state == RecordingState.recording;
  bool get isAutoPaused => state == RecordingState.autoPaused;

  double get avgSpeedKmh =>
      elapsedSeconds == 0 ? 0 : distanceMeters / elapsedSeconds * 3.6;

  double get calories => mode.caloriesFor(
        weightKg: weightKg,
        durationSeconds: elapsedSeconds,
      );

  double get fuelLiters => mode.fuelLitersFor(distanceMeters);

  void configure({
    required bool autoPause,
    required bool voice,
    required int voiceInterval,
    required double weight,
  }) {
    autoPauseEnabled = autoPause;
    voiceEnabled = voice;
    voiceIntervalMeters = voiceInterval;
    weightKg = weight;
    if (!isActive) {
      _nextVoiceAtMeters = voiceIntervalMeters.toDouble();
    }
  }

  void setMode(ActivityMode newMode) {
    if (isActive) return;
    mode = newMode;
    notifyListeners();
  }

  /// Ambil posisi awal untuk penanda peta sebelum perekaman dimulai.
  /// Tidak meminta izin baru; izin diminta saat tombol mulai ditekan.
  void _notify() => notifyListeners();

  Future<void> loadCurrentPosition() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
      final position = await Geolocator.getLastKnownPosition() ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 8),
            ),
          );
      currentPosition = position;
      gpsAccuracyMeters = position.accuracy;
      headingDegrees = position.heading;
      notifyListeners();
    } catch (_) {
      // Peta tetap berpusat di Padang bila posisi awal belum tersedia.
    }
  }

  Future<bool> ensureReadyToRecord() async {
    errorMessage = null;
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      errorMessage =
          'Layanan lokasi (GPS) belum aktif. Aktifkan GPS di pengaturan HP, lalu coba lagi.';
      notifyListeners();
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      errorMessage =
          'Izin lokasi ditolak. Kayuh butuh izin lokasi untuk merekam rute.';
      notifyListeners();
      return false;
    }
    if (permission == LocationPermission.deniedForever) {
      errorMessage =
          'Izin lokasi ditolak permanen. Buka Pengaturan > Aplikasi > Kayuh > Izin, lalu izinkan Lokasi.';
      notifyListeners();
      return false;
    }

    await RecordingNotificationService.requestPermission();
    await RecordingNotificationService.requestIgnoreBatteryOptimization();
    return true;
  }

  Future<void> start() async {
    if (!await ensureReadyToRecord()) return;

    points.clear();
    laps.clear();
    elapsedSeconds = 0;
    stoppedSeconds = 0;
    distanceMeters = 0;
    currentSpeedKmh = 0;
    maxSpeedKmh = 0;
    elevationGainMeters = 0;
    lastAnnouncement = null;
    _lastPosition = null;
    _autoPausePosition = null;
    _recordedPointDuringAutoPause = false;
    _lapStartDistance = 0;
    _lapStartSeconds = 0;
    _nextVoiceAtMeters = voiceIntervalMeters.toDouble();
    _startTime = DateTime.now();
    _lastMovementAt = DateTime.now();
    _lastClockTickAt = DateTime.now();
    state = RecordingState.recording;
    _bindNotificationActions();
    _startTimer();
    _listenPosition();
    _updateNotification();
    unawaited(_persistSession());
    notifyListeners();
  }

  void _startTimer() {
    _timer?.cancel();
    _lastClockTickAt ??= DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) async {
      await _drainNativePoints();
      _syncClock();
      _checkAutoPause();
      if ((elapsedSeconds + stoppedSeconds) % 5 == 0) {
        unawaited(_persistSession());
      }
      _updateNotification();
      notifyListeners();
    });
  }

  Future<void> _drainNativePoints() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (state != RecordingState.recording &&
        state != RecordingState.autoPaused) {
      return;
    }
    final batch = await RecordingNotificationService.drainNativePoints();
    if (batch.isEmpty) return;
    batch.sort((a, b) {
      final ta = (a['timestampMs'] as num?)?.toInt() ?? 0;
      final tb = (b['timestampMs'] as num?)?.toInt() ?? 0;
      return ta.compareTo(tb);
    });
    for (final m in batch) {
      final pos = Position(
        latitude: (m['lat'] as num).toDouble(),
        longitude: (m['lng'] as num).toDouble(),
        timestamp: DateTime.fromMillisecondsSinceEpoch(
          (m['timestampMs'] as num?)?.toInt() ??
              DateTime.now().millisecondsSinceEpoch,
        ),
        accuracy: (m['accuracy'] as num?)?.toDouble() ?? 15.0,
        altitude: (m['alt'] as num?)?.toDouble() ?? 0.0,
        altitudeAccuracy: 0.0,
        heading: (m['heading'] as num?)?.toDouble() ?? -1.0,
        headingAccuracy: 0.0,
        speed: (m['speed'] as num?)?.toDouble() ?? 0.0,
        speedAccuracy: 0.0,
      );
      _onPosition(pos, notify: false);
    }
    _updateNotification();
    notifyListeners();
  }

  void _checkAutoPause() {
    if (!autoPauseEnabled || state != RecordingState.recording) return;
    final lastMovement = _lastMovementAt;
    if (lastMovement == null) return;
    final stillFor = DateTime.now().difference(lastMovement).inSeconds;
    final pauseWaitSeconds =
        (mode == ActivityMode.motor || mode == ActivityMode.mobil) ? 15 : 10;
    if (currentSpeedKmh < 1.2 && stillFor >= pauseWaitSeconds) {
      state = RecordingState.autoPaused;
      currentSpeedKmh = 0;
      _autoPausePosition = currentPosition;
      _recordedPointDuringAutoPause = false;
    }
  }

  void _listenPosition({bool clearNativeBuffer = true}) {
    _positionSub?.cancel();
    _positionSub = null;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(
        RecordingNotificationService.startNativeTracking(
          title: 'Kayuah · Merekam ${mode.label}',
          body: 'Perekaman GPS tetap berjalan saat layar mati.',
          isPaused: false,
          clearBuffer: clearNativeBuffer,
        ),
      );
      return;
    }

    final LocationSettings locationSettings;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      locationSettings = AppleSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        activityType: ActivityType.fitness,
        distanceFilter: 0,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
      );
    } else {
      locationSettings = const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 0,
      );
    }

    _positionSub = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      _onPosition,
      onError: (Object e) {
        errorMessage = 'GPS bermasalah: $e';
        notifyListeners();
      },
    );
  }

  TrackPoint _toTrackPoint(Position pos) => TrackPoint(
        lat: pos.latitude,
        lng: pos.longitude,
        elevation: pos.altitude,
        timestamp: pos.timestamp,
      );

  void _checkVoiceAnnouncement() {
    if (!voiceEnabled || voiceIntervalMeters <= 0) return;
    if (distanceMeters < _nextVoiceAtMeters) return;
    final km = distanceMeters / 1000;
    final message =
        'Jarak ${formatDecimal(km, digits: km < 10 ? 1 : 0)} kilometer. '
        'Waktu ${formatDurationLong(elapsedSeconds)}. '
        'Kecepatan rata-rata ${formatDecimal(avgSpeedKmh)} kilometer per jam.';
    lastAnnouncement = message;
    onVoiceAnnouncement?.call(message);
    while (_nextVoiceAtMeters <= distanceMeters) {
      _nextVoiceAtMeters += voiceIntervalMeters;
    }
  }

  void pause() {
    if (state != RecordingState.recording &&
        state != RecordingState.autoPaused) {
      return;
    }
    _syncClock();
    state = RecordingState.paused;
    currentSpeedKmh = 0;
    _positionSub?.pause();
    unawaited(_persistSession());
    notifyListeners();
  }

  void resume() {
    if (state != RecordingState.paused &&
        state != RecordingState.autoPaused) {
      return;
    }
    _syncClock();
    state = RecordingState.recording;
    _lastPosition = null; // Jangan hitung jarak selama jeda.
    _lastMovementAt = DateTime.now();
    _lastClockTickAt = DateTime.now();
    if (_positionSub == null) {
      _listenPosition(clearNativeBuffer: false);
    } else {
      _positionSub?.resume();
    }
    unawaited(_persistSession());
    notifyListeners();
  }

  void addLap() {
    if (!isActive) return;
    laps.add(
      Lap(
        laps.length + 1,
        distanceMeters - _lapStartDistance,
        elapsedSeconds - _lapStartSeconds,
      ),
    );
    _lapStartDistance = distanceMeters;
    _lapStartSeconds = elapsedSeconds;
    unawaited(_persistSession());
    notifyListeners();
  }

  /// Menghentikan perekaman dan mengembalikan aktivitas siap simpan.
  ActivityModel finish() {
    _syncClock();
    _timer?.cancel();
    _positionSub?.cancel();
    _positionSub = null;
    final start = _startTime ?? DateTime.now();
    final hour = start.hour;
    final waktu = hour < 10
        ? 'pagi'
        : hour < 15
            ? 'siang'
            : hour < 18
                ? 'sore'
                : 'malam';
    final activity = ActivityModel(
      title: '${mode.activityVerb} $waktu',
      sportType: mode.label,
      startTime: start,
      durationSeconds: elapsedSeconds,
      distanceMeters: distanceMeters,
      avgSpeedKmh: avgSpeedKmh,
      maxSpeedKmh: maxSpeedKmh,
      elevationGainMeters: elevationGainMeters,
      points: List.of(points),
      stoppedSeconds: stoppedSeconds,
      source: 'manual',
    );
    state = RecordingState.idle;
    points.clear();
    laps.clear();
    elapsedSeconds = 0;
    stoppedSeconds = 0;
    distanceMeters = 0;
    currentSpeedKmh = 0;
    maxSpeedKmh = 0;
    elevationGainMeters = 0;
    lastAnnouncement = null;
    _lastPosition = null;
    _autoPausePosition = null;
    _lastMovementAt = null;
    _lastClockTickAt = null;
    _lapStartDistance = 0;
    _lapStartSeconds = 0;
    unawaited(RecordingNotificationService.stopNativeTracking());
    unawaited(RecordingNotificationService.cancel());
    unawaited(_clearPersistedSession());
    notifyListeners();
    return activity;
  }

  void discard() {
    _timer?.cancel();
    _positionSub?.cancel();
    _positionSub = null;
    state = RecordingState.idle;
    points.clear();
    laps.clear();
    elapsedSeconds = 0;
    stoppedSeconds = 0;
    distanceMeters = 0;
    currentSpeedKmh = 0;
    maxSpeedKmh = 0;
    elevationGainMeters = 0;
    lastAnnouncement = null;
    _lastPosition = null;
    _autoPausePosition = null;
    unawaited(RecordingNotificationService.stopNativeTracking());
    unawaited(RecordingNotificationService.cancel());
    unawaited(_clearPersistedSession());
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _positionSub?.cancel();
    super.dispose();
  }
}
