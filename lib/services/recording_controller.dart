import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity.dart';
import '../models/activity_mode.dart';
import '../utils/formatters.dart';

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
  Timer? _timer;
  StreamSubscription<Position>? _positionSub;
  Position? _lastPosition;
  Position? _autoPausePosition;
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

  Future<void> start() async {
    errorMessage = null;
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      errorMessage =
          'Layanan lokasi (GPS) belum aktif. Aktifkan GPS di pengaturan HP, lalu coba lagi.';
      notifyListeners();
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      errorMessage =
          'Izin lokasi ditolak. Kayuh butuh izin lokasi untuk merekam rute.';
      notifyListeners();
      return;
    }
    if (permission == LocationPermission.deniedForever) {
      errorMessage =
          'Izin lokasi ditolak permanen. Buka Pengaturan > Aplikasi > Kayuh > Izin, lalu izinkan Lokasi.';
      notifyListeners();
      return;
    }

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
    _lapStartDistance = 0;
    _lapStartSeconds = 0;
    _nextVoiceAtMeters = voiceIntervalMeters.toDouble();
    _startTime = DateTime.now();
    _lastMovementAt = DateTime.now();
    state = RecordingState.recording;
    _startTimer();
    _listenPosition();
    unawaited(_persistSession());
    notifyListeners();
  }

  /// Melanjutkan otomatis sesi perekaman yang belum sempat di-Stop
  /// saat aplikasi sebelumnya ditutup atau terhenti oleh sistem.
  Future<bool> restorePendingSession() async {
    if (isActive) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('activeRecordingV1');
      if (raw == null || raw.isEmpty) return false;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final savedState = (data['state'] as String?) ?? 'idle';
      if (savedState == 'idle') return false;

      mode = activityModeFromLabel((data['mode'] as String?) ?? 'Sepeda');
      _startTime = DateTime.tryParse((data['startTime'] as String?) ?? '') ??
          DateTime.now();
      elapsedSeconds = (data['elapsedSeconds'] as num?)?.toInt() ?? 0;
      stoppedSeconds = (data['stoppedSeconds'] as num?)?.toInt() ?? 0;
      distanceMeters = (data['distanceMeters'] as num?)?.toDouble() ?? 0;
      maxSpeedKmh = (data['maxSpeedKmh'] as num?)?.toDouble() ?? 0;
      elevationGainMeters =
          (data['elevationGainMeters'] as num?)?.toDouble() ?? 0;
      _lapStartDistance =
          (data['lapStartDistance'] as num?)?.toDouble() ?? 0;
      _lapStartSeconds = (data['lapStartSeconds'] as num?)?.toInt() ?? 0;

      points
        ..clear()
        ..addAll(
          ((data['points'] as List?) ?? const []).map(
            (e) => TrackPoint.fromMap(Map<String, dynamic>.from(e as Map)),
          ),
        );
      laps
        ..clear()
        ..addAll(
          ((data['laps'] as List?) ?? const []).map((e) {
            final m = Map<String, dynamic>.from(e as Map);
            return Lap(
              (m['number'] as num?)?.toInt() ?? 1,
              (m['distanceMeters'] as num?)?.toDouble() ?? 0,
              (m['durationSeconds'] as num?)?.toInt() ?? 0,
            );
          }),
        );

      // Bila sebelumnya sedang merekam, tambahkan jeda waktu saat app tertutup.
      final updatedAt = DateTime.tryParse((data['updatedAt'] as String?) ?? '');
      if (savedState == 'recording' && updatedAt != null) {
        final gap = DateTime.now().difference(updatedAt).inSeconds;
        if (gap > 0 && gap < 6 * 3600) {
          elapsedSeconds += gap;
        }
      }

      _lastPosition = null;
      _lastMovementAt = DateTime.now();
      state = savedState == 'paused'
          ? RecordingState.paused
          : RecordingState.recording;
      _startTimer();
      if (state == RecordingState.recording) {
        _listenPosition();
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> persistNow() => _persistSession();

  Future<void> _persistSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!isActive) {
        await prefs.remove('activeRecordingV1');
        return;
      }
      final payload = {
        'state': state.name,
        'mode': mode.label,
        'startTime': (_startTime ?? DateTime.now()).toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
        'elapsedSeconds': elapsedSeconds,
        'stoppedSeconds': stoppedSeconds,
        'distanceMeters': distanceMeters,
        'maxSpeedKmh': maxSpeedKmh,
        'elevationGainMeters': elevationGainMeters,
        'lapStartDistance': _lapStartDistance,
        'lapStartSeconds': _lapStartSeconds,
        'points': points.map((p) => p.toMap()).toList(),
        'laps': laps
            .map((l) => {
                  'number': l.number,
                  'distanceMeters': l.distanceMeters,
                  'durationSeconds': l.durationSeconds,
                })
            .toList(),
      };
      await prefs.setString('activeRecordingV1', jsonEncode(payload));
    } catch (_) {}
  }

  Future<void> _clearPersistedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('activeRecordingV1');
    } catch (_) {}
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      switch (state) {
        case RecordingState.recording:
          elapsedSeconds++;
          _checkAutoPause();
        case RecordingState.paused:
        case RecordingState.autoPaused:
          stoppedSeconds++;
        case RecordingState.idle:
          break;
      }
      if ((elapsedSeconds + stoppedSeconds) % 5 == 0) {
        unawaited(_persistSession());
      }
      notifyListeners();
    });
  }

  void _checkAutoPause() {
    if (!autoPauseEnabled || state != RecordingState.recording) return;
    final lastMovement = _lastMovementAt;
    if (lastMovement == null) return;
    final stillFor = DateTime.now().difference(lastMovement).inSeconds;
    if (currentSpeedKmh < 1 && stillFor >= 5) {
      state = RecordingState.autoPaused;
      currentSpeedKmh = 0;
      _autoPausePosition = currentPosition;
    }
  }

  void _listenPosition() {
    _positionSub?.cancel();
    final LocationSettings locationSettings;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      locationSettings = AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 2,
        intervalDuration: const Duration(seconds: 2),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'Kayuh sedang merekam rute',
          notificationText:
              'Perekaman berjalan di latar belakang hingga tombol Stop ditekan.',
          enableWakeLock: true,
          setOngoing: true,
          notificationIcon: AndroidResource(
            name: 'ic_launcher',
            defType: 'mipmap',
          ),
        ),
      );
    } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      locationSettings = AppleSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        activityType: ActivityType.fitness,
        distanceFilter: 2,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
      );
    } else {
      locationSettings = const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 2,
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

  void _onPosition(Position pos) {
    currentPosition = pos;
    gpsAccuracyMeters = pos.accuracy;
    headingDegrees = pos.heading;
    final speed = pos.speed < 0 ? 0.0 : pos.speed * 3.6;

    if (state == RecordingState.autoPaused) {
      final pausePos = _autoPausePosition;
      final moved = pausePos == null
          ? 0.0
          : Geolocator.distanceBetween(
              pausePos.latitude,
              pausePos.longitude,
              pos.latitude,
              pos.longitude,
            );
      if (speed >= 2.5 || moved >= 10) {
        state = RecordingState.recording;
        _lastPosition = pos;
        _lastMovementAt = DateTime.now();
        currentSpeedKmh = speed;
        points.add(_toTrackPoint(pos));
      }
      notifyListeners();
      return;
    }

    if (state != RecordingState.recording) {
      notifyListeners();
      return;
    }

    final last = _lastPosition;
    var segmentDistance = 0.0;
    if (last != null) {
      segmentDistance = Geolocator.distanceBetween(
        last.latitude,
        last.longitude,
        pos.latitude,
        pos.longitude,
      );
      // Abaikan lompatan GPS yang tidak masuk akal dan getaran diam.
      if (segmentDistance >= 1 && segmentDistance < 100) {
        distanceMeters += segmentDistance;
      } else {
        segmentDistance = 0;
      }
      final elevDiff = pos.altitude - last.altitude;
      if (elevDiff > 1 && elevDiff < 30) {
        elevationGainMeters += elevDiff;
      }
    }

    _lastPosition = pos;
    points.add(_toTrackPoint(pos));
    currentSpeedKmh = speed;
    if (speed > maxSpeedKmh && speed < 180) {
      maxSpeedKmh = speed;
    }
    if (speed >= 1 || segmentDistance >= 3) {
      _lastMovementAt = DateTime.now();
    }
    _checkVoiceAnnouncement();
    notifyListeners();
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
    state = RecordingState.recording;
    _lastPosition = null; // Jangan hitung jarak selama jeda.
    _lastMovementAt = DateTime.now();
    if (_positionSub == null) {
      _listenPosition();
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
    currentSpeedKmh = 0;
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
