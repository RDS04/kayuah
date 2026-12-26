part of 'recording_controller.dart';

extension RecordingGpsLogic on RecordingController {
  void _syncClock() {
    final now = DateTime.now();
    final prev = _lastClockTickAt;
    if (prev == null) {
      _lastClockTickAt = now;
      return;
    }
    final delta = now.difference(prev).inSeconds;
    if (delta <= 0) return;
    _lastClockTickAt = prev.add(Duration(seconds: delta));
    switch (state) {
      case RecordingState.recording:
        elapsedSeconds += delta;
      case RecordingState.paused:
      case RecordingState.autoPaused:
        stoppedSeconds += delta;
      case RecordingState.idle:
        break;
    }
  }

  double _maxRealisticSpeedMs() =>
      (mode == ActivityMode.motor || mode == ActivityMode.mobil) ? 55.0 : 35.0;

  void _onPosition(Position pos) {
    _syncClock();
    currentPosition = pos;
    gpsAccuracyMeters = pos.accuracy;
    if (pos.heading >= 0) {
      headingDegrees = pos.heading;
    }

    // Saat offline (terutama di dalam mobil/motor), akurasi GPS mentah sering
    // berada di kisaran 70–180 m; hanya abaikan lonjakan ekstrem (> 200 m
    // untuk kendaraan, > 120 m untuk sepeda/lari/jalan).
    final maxAllowedAccuracy =
        (mode == ActivityMode.motor || mode == ActivityMode.mobil)
            ? 200.0
            : 120.0;
    if (points.isNotEmpty && pos.accuracy > maxAllowedAccuracy) {
      _notify();
      return;
    }

    final gpsSpeedKmh = pos.speed > 0 ? pos.speed * 3.6 : 0.0;

    if (state == RecordingState.autoPaused) {
      final pausePos = _autoPausePosition ?? _lastPosition;
      final moved = pausePos == null
          ? 0.0
          : Geolocator.distanceBetween(
              pausePos.latitude,
              pausePos.longitude,
              pos.latitude,
              pos.longitude,
            );
      final pauseDt = pausePos == null
          ? 0.0
          : pos.timestamp.difference(pausePos.timestamp).inMilliseconds / 1000.0;
      final derivedKmh =
          (pauseDt >= 0.8 && moved > 0) ? (moved / pauseDt) * 3.6 : 0.0;
      final effectiveSpeed = gpsSpeedKmh >= 0.5 ? gpsSpeedKmh : derivedKmh;

      if (effectiveSpeed >= 2.2 || moved >= 6) {
        state = RecordingState.recording;
        final maxValidMoved =
            math.max(120.0, math.max(1.0, pauseDt) * _maxRealisticSpeedMs());
        if (moved >= 1.5 && moved <= maxValidMoved) {
          distanceMeters += moved;
        }
        _lastPosition = pos;
        _lastMovementAt = DateTime.now();
        currentSpeedKmh = effectiveSpeed < 180 ? effectiveSpeed : 0;
        if (currentSpeedKmh > maxSpeedKmh) {
          maxSpeedKmh = currentSpeedKmh;
        }
        points.add(_toTrackPoint(pos));
        _checkVoiceAnnouncement();
      }
      _updateNotification();
      _notify();
      return;
    }

    if (state != RecordingState.recording) {
      _notify();
      return;
    }

    final last = _lastPosition;
    var segmentDistance = 0.0;
    var dtSeconds = 0.0;
    if (last != null) {
      dtSeconds =
          pos.timestamp.difference(last.timestamp).inMilliseconds / 1000.0;
      segmentDistance = Geolocator.distanceBetween(
        last.latitude,
        last.longitude,
        pos.latitude,
        pos.longitude,
      );
      final minSegment = pos.accuracy <= 25 ? 1.5 : 3.0;
      final maxSegment = math.max(
        120.0,
        math.max(1.0, dtSeconds) * _maxRealisticSpeedMs(),
      );
      if (segmentDistance >= minSegment && segmentDistance <= maxSegment) {
        distanceMeters += segmentDistance;
      } else {
        segmentDistance = 0;
      }
      final elevDiff = pos.altitude - last.altitude;
      if (elevDiff > 1 && elevDiff < 30) {
        elevationGainMeters += elevDiff;
      }
    }

    final derivedSpeedKmh = (dtSeconds >= 0.8 && segmentDistance > 0)
        ? (segmentDistance / dtSeconds) * 3.6
        : 0.0;
    final effectiveSpeed = gpsSpeedKmh >= 0.5
        ? gpsSpeedKmh
        : (derivedSpeedKmh < 180 ? derivedSpeedKmh : 0.0);

    _lastPosition = pos;
    points.add(_toTrackPoint(pos));
    currentSpeedKmh = effectiveSpeed;
    if (effectiveSpeed > maxSpeedKmh && effectiveSpeed < 180) {
      maxSpeedKmh = effectiveSpeed;
    }
    if (effectiveSpeed >= 1.2 || segmentDistance >= 2.5) {
      _lastMovementAt = DateTime.now();
    }
    _checkVoiceAnnouncement();
    _updateNotification();
    _notify();
  }
}
