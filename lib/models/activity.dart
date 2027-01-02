import 'dart:convert';
import 'dart:math' as math;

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
        'esp32' => 'Dari JEJAK by Kayuah',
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
    final parsedPoints = rawPoints
        .map((e) => TrackPoint.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final duration = (map['durationSeconds'] as num).toInt();
    final storedDistance = (map['distanceMeters'] as num).toDouble();
    final storedAvg = (map['avgSpeedKmh'] as num).toDouble();
    final routeDistance = _routeDistanceMeters(parsedPoints);
    final useRouteDistance =
        parsedPoints.length >= 2 && routeDistance > storedDistance * 1.15;
    final effectiveDistance =
        useRouteDistance ? routeDistance : storedDistance;
    final effectiveAvg = useRouteDistance && duration > 0
        ? (effectiveDistance / duration) * 3.6
        : storedAvg;
    return ActivityModel(
      id: map['id'] as int?,
      title: map['title'] as String,
      sportType: map['sportType'] as String,
      startTime: DateTime.parse(map['startTime'] as String),
      durationSeconds: duration,
      distanceMeters: effectiveDistance,
      avgSpeedKmh: effectiveAvg,
      maxSpeedKmh: (map['maxSpeedKmh'] as num).toDouble(),
      elevationGainMeters: (map['elevationGainMeters'] as num).toDouble(),
      points: parsedPoints,
      stoppedSeconds: (map['stoppedSeconds'] as num?)?.toInt() ?? 0,
      photoPath: map['photoPath'] as String?,
      source: map['source'] as String? ?? 'manual',
    );
  }

  static double _routeDistanceMeters(List<TrackPoint> pts) {
    if (pts.length < 2) return 0;
    var total = 0.0;
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1];
      final b = pts[i];
      final d = _haversineMeters(a.lat, a.lng, b.lat, b.lng);
      final dtSec = b.timestamp.difference(a.timestamp).inSeconds.abs();
      final maxStep = math.max(150.0, dtSec * 55.0);
      if (d >= 1.0 && d <= maxStep) {
        total += d;
      }
    }
    return total;
  }

  static double _haversineMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusM = 6371000.0;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLon = (lon2 - lon1) * math.pi / 180;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return earthRadiusM * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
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
