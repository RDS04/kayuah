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

  void _onPosition(Position pos, {bool notify = true}) {
    _syncClock();
    currentPosition = pos;
    gpsAccuracyMeters = pos.accuracy;
    if (pos.heading >= 0) {
      headingDegrees = pos.heading;
    }

    // Saat offline (terutama di dalam mobil/motor), akurasi GPS mentah sering
    // berada di kisaran 70–180 m. Titik berakurasi buruk (> 200 m untuk
    // kendaraan, > 120 m untuk sepeda/lari/jalan) TIDAK dibuang dari garis
    // rute — kalau dibuang, rute berkelok bisa tercatat garis lurus karena
    // titik tengahnya hilang. Titik seperti itu tetap disimpan (dengan
    // jarak minimum dari titik tersimpan terakhir agar tidak scribble saat
    // diam), tetapi segmennya tidak dihitung ke jarak/elevasi supaya angka
    // jarak tidak melompat.
    final maxAllowedAccuracy =
        (mode == ActivityMode.motor || mode == ActivityMode.mobil)
            ? 200.0
            : 120.0;
    final poorAccuracy =
        points.isNotEmpty && pos.accuracy > maxAllowedAccuracy;

    // Jarak posisi ini dari titik rute terakhir yang benar-benar tersimpan.
    final distanceFromStoredPoint = points.isEmpty
        ? double.infinity
        : Geolocator.distanceBetween(
            points.last.lat,
            points.last.lng,
            pos.latitude,
            pos.longitude,
          );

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
      final derivedKmh = (!poorAccuracy && pauseDt >= 0.8 && moved > 0)
          ? (moved / pauseDt) * 3.6
          : 0.0;
      final effectiveSpeed = gpsSpeedKmh >= 0.5 ? gpsSpeedKmh : derivedKmh;

      // Titik berakurasi buruk tidak boleh memicu lanjut hanya dari jarak
      // gesernya (jitter GPS bisa > 6 m saat diam); kecepatan GPS tetap
      // boleh memicu lanjut.
      final shouldResume =
          effectiveSpeed >= 2.2 || (!poorAccuracy && moved >= 6);

      if (shouldResume) {
        state = RecordingState.recording;
        final maxValidMoved =
            math.max(120.0, math.max(1.0, pauseDt) * _maxRealisticSpeedMs());
        // Bila titik selama auto-pause sudah dicatat ke garis rute, jarak
        // dari posisi awal pause tidak ditambahkan lagi agar tidak
        // terhitung dobel.
        if (!_recordedPointDuringAutoPause &&
            !poorAccuracy &&
            moved >= 1.5 &&
            moved <= maxValidMoved) {
          distanceMeters += moved;
        }
        _recordedPointDuringAutoPause = false;
        _lastPosition = pos;
        _lastMovementAt = pos.timestamp;
        currentSpeedKmh = effectiveSpeed < 180 ? effectiveSpeed : 0;
        if (currentSpeedKmh > maxSpeedKmh) {
          maxSpeedKmh = currentSpeedKmh;
        }
        points.add(_toTrackPoint(pos));
        _checkVoiceAnnouncement();
      } else {
        // Selama auto-pause titik rute tetap dicatat (tanpa menambah jarak)
        // supaya tidak ada celah garis lurus bila ternyata tetap bergerak
        // pelan. Jarak minimum dari titik tersimpan terakhir mencegah
        // scribble saat benar-benar diam; titik berakurasi buruk memakai
        // jarak minimum yang lebih besar.
        final minPointDistance = poorAccuracy ? 10.0 : 5.0;
        if (distanceFromStoredPoint >= minPointDistance) {
          points.add(_toTrackPoint(pos));
          _recordedPointDuringAutoPause = true;
        }
      }
      if (notify) {
        _updateNotification();
        _notify();
      }
      return;
    }

    if (state != RecordingState.recording) {
      if (notify) _notify();
      return;
    }

    final last = _lastPosition;
    var segmentDistance = 0.0;
    var dtSeconds = 0.0;
    var advanceReference = last == null;
    if (last != null) {
      dtSeconds =
          pos.timestamp.difference(last.timestamp).inMilliseconds / 1000.0;
      segmentDistance = Geolocator.distanceBetween(
        last.latitude,
        last.longitude,
        pos.latitude,
        pos.longitude,
      );
      final minSegment = pos.accuracy <= 25 ? 1.2 : 2.5;
      final maxSegment = math.max(
        150.0,
        math.max(1.0, dtSeconds) * _maxRealisticSpeedMs(),
      );
      final segmentReliable =
          !poorAccuracy && last.accuracy <= maxAllowedAccuracy;
      if (segmentReliable &&
          segmentDistance >= minSegment &&
          segmentDistance <= maxSegment) {
        distanceMeters += segmentDistance;
        advanceReference = true;
      } else if (segmentDistance > maxSegment) {
        advanceReference = true;
        segmentDistance = 0;
      } else {
        // Gerakan < minSegment: tahan _lastPosition agar terakumulasi ke titik berikutnya.
        segmentDistance = 0;
      }
      final elevDiff = pos.altitude - last.altitude;
      if (advanceReference && segmentReliable && elevDiff > 1 && elevDiff < 30) {
        elevationGainMeters += elevDiff;
      }
    }

    final derivedSpeedKmh = (dtSeconds >= 0.8 && segmentDistance > 0)
        ? (segmentDistance / dtSeconds) * 3.6
        : 0.0;
    final effectiveSpeed = gpsSpeedKmh >= 0.5
        ? gpsSpeedKmh
        : (derivedSpeedKmh < 180 ? derivedSpeedKmh : 0.0);

    if (advanceReference) {
      _lastPosition = pos;
      if (!poorAccuracy || distanceFromStoredPoint >= 10) {
        points.add(_toTrackPoint(pos));
      }
    }
    currentSpeedKmh = effectiveSpeed;
    if (effectiveSpeed > maxSpeedKmh && effectiveSpeed < 180) {
      maxSpeedKmh = effectiveSpeed;
    }
    if (effectiveSpeed >= 1.2 || segmentDistance >= 2.0) {
      _lastMovementAt = pos.timestamp;
    }
    _checkVoiceAnnouncement();
    if (notify) {
      _updateNotification();
      _notify();
    }
  }
}
