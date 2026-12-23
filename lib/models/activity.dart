import 'dart:convert';

import 'activity_mode.dart';

class TrackPoint {
  final double lat;
  final double lng;
  final double elevation;
  final DateTime timestamp;

  const TrackPoint({
    required this.lat,
    required this.lng,
    required this.elevation,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'lat': lat,
        'lng': lng,
        'elevation': elevation,
        'timestamp': timestamp.toIso8601String(),
      };

  factory TrackPoint.fromMap(Map<String, dynamic> map) => TrackPoint(
        lat: (map['lat'] as num).toDouble(),
        lng: (map['lng'] as num).toDouble(),
        elevation: (map['elevation'] as num?)?.toDouble() ?? 0,
        timestamp: DateTime.parse(map['timestamp'] as String),
      );
}

class ActivityModel {
  final int? id;
  final String title;

  /// Label mode: Sepeda, Lari, Jalan, Motor, atau Mobil.
  final String sportType;
  final DateTime startTime;

  /// Waktu bergerak, tidak termasuk jeda manual/auto-pause.
  final int durationSeconds;
  final double distanceMeters;
  final double avgSpeedKmh;
  final double maxSpeedKmh;
  final double elevationGainMeters;
  final List<TrackPoint> points;

  /// Total waktu berhenti selama perekaman.
  final int stoppedSeconds;

  /// Path foto di HP, `sample` untuk foto contoh bawaan, atau null.
  final String? photoPath;

  /// Sumber data: `manual`, `esp32`, atau `watch`.
  final String source;

  const ActivityModel({
    this.id,
    required this.title,
    required this.sportType,
    required this.startTime,
    required this.durationSeconds,
    required this.distanceMeters,
    required this.avgSpeedKmh,
    required this.maxSpeedKmh,
    required this.elevationGainMeters,
    required this.points,
    this.stoppedSeconds = 0,
    this.photoPath,
    this.source = 'manual',
  });

  ActivityMode get mode => activityModeFromLabel(sportType);
  bool get isVehicle => mode.isVehicle;
  bool get isExample => title.startsWith('Contoh:');
  bool get hasSamplePhoto => photoPath == 'sample';
  bool get hasPhoto => photoPath != null && photoPath!.isNotEmpty;

  double caloriesForWeight(double weightKg) => mode.caloriesFor(
        weightKg: weightKg,
        durationSeconds: durationSeconds,
      );

  double get fuelLiters => mode.fuelLitersFor(distanceMeters);

  double get paceSecondsPerKm {
    if (distanceMeters <= 0) return 0;
    return durationSeconds / (distanceMeters / 1000);
  }

  String get sourceLabel => switch (source) {
        'esp32' => 'Dari alat ESP32',
        'watch' => 'Dari jam',
        _ => 'Direkam di HP',
      };

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'sportType': sportType,
        'startTime': startTime.toIso8601String(),
        'durationSeconds': durationSeconds,
        'distanceMeters': distanceMeters,
        'avgSpeedKmh': avgSpeedKmh,
        'maxSpeedKmh': maxSpeedKmh,
        'elevationGainMeters': elevationGainMeters,
        'points': jsonEncode(points.map((p) => p.toMap()).toList()),
        'stoppedSeconds': stoppedSeconds,
        'photoPath': photoPath,
        'source': source,
      };

  factory ActivityModel.fromMap(Map<String, dynamic> map) {
    final rawPoints = jsonDecode(map['points'] as String? ?? '[]') as List;
    return ActivityModel(
      id: map['id'] as int?,
      title: map['title'] as String,
      sportType: map['sportType'] as String,
      startTime: DateTime.parse(map['startTime'] as String),
      durationSeconds: (map['durationSeconds'] as num).toInt(),
      distanceMeters: (map['distanceMeters'] as num).toDouble(),
      avgSpeedKmh: (map['avgSpeedKmh'] as num).toDouble(),
      maxSpeedKmh: (map['maxSpeedKmh'] as num).toDouble(),
      elevationGainMeters: (map['elevationGainMeters'] as num).toDouble(),
      points: rawPoints
          .map((e) => TrackPoint.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      stoppedSeconds: (map['stoppedSeconds'] as num?)?.toInt() ?? 0,
      photoPath: map['photoPath'] as String?,
      source: map['source'] as String? ?? 'manual',
    );
  }

  ActivityModel copyWith({
    int? id,
    String? title,
    String? sportType,
    DateTime? startTime,
    int? durationSeconds,
    double? distanceMeters,
    double? avgSpeedKmh,
    double? maxSpeedKmh,
    double? elevationGainMeters,
    List<TrackPoint>? points,
    int? stoppedSeconds,
    String? photoPath,
    bool clearPhoto = false,
    String? source,
  }) {
    return ActivityModel(
      id: id ?? this.id,
      title: title ?? this.title,
      sportType: sportType ?? this.sportType,
      startTime: startTime ?? this.startTime,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      avgSpeedKmh: avgSpeedKmh ?? this.avgSpeedKmh,
      maxSpeedKmh: maxSpeedKmh ?? this.maxSpeedKmh,
      elevationGainMeters: elevationGainMeters ?? this.elevationGainMeters,
      points: points ?? this.points,
      stoppedSeconds: stoppedSeconds ?? this.stoppedSeconds,
      photoPath: clearPhoto ? null : photoPath ?? this.photoPath,
      source: source ?? this.source,
    );
  }
}
