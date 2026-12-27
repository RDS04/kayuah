part of 'device_profile_screen.dart';

/// Satu minggu data contoh: jarak km, waktu menit, kenaikan elevasi m.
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

/// Data contoh pratinjau: 12 minggu terakhir per mode, urut dari minggu
/// paling lama ke minggu berjalan. Ganti dengan data API bila sudah ada.
const Map<ActivityMode, List<_WeekStat>> _sampleWeekly = {
  ActivityMode.sepeda: [
    _WeekStat(64, 210, 180),
    _WeekStat(58, 195, 150),
    _WeekStat(72, 235, 220),
    _WeekStat(66, 218, 190),
    _WeekStat(80, 260, 260),
    _WeekStat(74, 244, 230),
    _WeekStat(88, 285, 300),
    _WeekStat(82, 270, 275),
    _WeekStat(95, 305, 340),
    _WeekStat(90, 292, 310),
    _WeekStat(102, 330, 380),
    _WeekStat(86, 278, 295),
  ],
  ActivityMode.lari: [
    _WeekStat(21, 118, 90),
    _WeekStat(18, 104, 75),
    _WeekStat(24, 132, 110),
    _WeekStat(20, 112, 85),
    _WeekStat(27, 146, 130),
    _WeekStat(23, 126, 100),
    _WeekStat(30, 160, 150),
    _WeekStat(26, 140, 120),
    _WeekStat(33, 174, 175),
    _WeekStat(29, 154, 140),
    _WeekStat(36, 188, 195),
    _WeekStat(26.4, 127, 103),
  ],
  ActivityMode.jalan: [
    _WeekStat(14, 210, 60),
    _WeekStat(12, 182, 50),
    _WeekStat(16, 238, 72),
    _WeekStat(15, 224, 66),
    _WeekStat(18, 266, 84),
    _WeekStat(16, 240, 74),
    _WeekStat(20, 294, 96),
    _WeekStat(18, 268, 86),
    _WeekStat(22, 322, 108),
    _WeekStat(20, 296, 98),
    _WeekStat(24, 350, 120),
    _WeekStat(19, 282, 92),
  ],
  ActivityMode.motor: [
    _WeekStat(96, 168, 240),
    _WeekStat(88, 154, 210),
    _WeekStat(112, 192, 300),
    _WeekStat(104, 180, 270),
    _WeekStat(128, 216, 350),
    _WeekStat(118, 202, 320),
    _WeekStat(140, 236, 410),
    _WeekStat(132, 224, 380),
    _WeekStat(156, 260, 470),
    _WeekStat(146, 246, 430),
    _WeekStat(168, 282, 520),
    _WeekStat(138, 234, 400),
  ],
  ActivityMode.mobil: [
    _WeekStat(142, 196, 320),
    _WeekStat(128, 178, 280),
    _WeekStat(164, 224, 390),
    _WeekStat(152, 210, 355),
    _WeekStat(186, 252, 460),
    _WeekStat(172, 236, 420),
    _WeekStat(204, 276, 520),
    _WeekStat(192, 262, 485),
    _WeekStat(228, 306, 600),
    _WeekStat(214, 290, 555),
    _WeekStat(246, 330, 660),
    _WeekStat(198, 270, 500),
  ],
};
