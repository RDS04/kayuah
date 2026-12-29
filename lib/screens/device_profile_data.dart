part of 'device_profile_screen.dart';

/// Statistik satu minggu dari rekaman aktivitas: jarak km, waktu menit, kenaikan elevasi m.
class _WeekStat {
  final double distanceKm;
  final int minutes;
  final int elevationMeters;

  const _WeekStat(this.distanceKm, this.minutes, this.elevationMeters);
}

/// Akun pengguna lain dari database MySQL `kayuah`.
class _Person {
  final int userId;
  final String name;
  final String subtitle;
  final int activitiesCount;
  bool following;

  _Person(
    this.userId,
    this.name,
    this.subtitle, {
    this.activitiesCount = 0,
    this.following = false,
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'K';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1))
        .toUpperCase();
  }
}