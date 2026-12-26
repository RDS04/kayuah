part of 'recording_controller.dart';

extension RecordingSessionStorage on RecordingController {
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
      _lastClockTickAt = DateTime.now();
      state = savedState == 'paused'
          ? RecordingState.paused
          : RecordingState.recording;
      _startTimer();
      if (state == RecordingState.recording) {
        _listenPosition();
      }
      _notify();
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

  void _bindNotificationActions() {
    RecordingNotificationService.setActionHandler((action) async {
      switch (action) {
        case 'pause':
          pause();
          _updateNotification();
        case 'resume':
          resume();
          _updateNotification();
        case 'stop':
          if (onStopFromNotification != null) {
            await onStopFromNotification!();
          } else {
            finish();
          }
      }
    });
  }

  void _updateNotification() {
    if (!isActive) return;
    final status = switch (state) {
      RecordingState.recording => 'Merekam ${mode.label}',
      RecordingState.paused => '${mode.label} dijeda',
      RecordingState.autoPaused => '${mode.label} berhenti sementara',
      RecordingState.idle => '',
    };
    unawaited(
      RecordingNotificationService.showOrUpdate(
        title: 'Kayuh · $status',
        body: 'Jarak ${formatDistance(distanceMeters)} · '
            'Waktu ${formatDuration(elapsedSeconds)} · '
            '${formatSpeed(currentSpeedKmh)}',
        isPaused: state != RecordingState.recording,
      ),
    );
  }
}
