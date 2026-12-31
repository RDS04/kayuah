/// Lima mode gerak Kayuh.
///
/// Nilai label disimpan apa adanya di database (`sportType`) agar data
/// versi lama tetap terbaca.
enum ActivityMode { sepeda, lari, jalan, motor, mobil }

extension ActivityModeX on ActivityMode {
  String get label => switch (this) {
        ActivityMode.sepeda => 'Sepeda',
        ActivityMode.lari => 'Lari',
        ActivityMode.jalan => 'Jalan',
        ActivityMode.motor => 'Motor',
        ActivityMode.mobil => 'Mobil',
      };

  String get startLabel => switch (this) {
        ActivityMode.sepeda => 'Mulai Gowes',
        ActivityMode.lari => 'Mulai Lari',
        ActivityMode.jalan => 'Mulai Jalan',
        ActivityMode.motor => 'Mulai Motoran',
        ActivityMode.mobil => 'Mulai Berkendara',
      };

  String get activityVerb => switch (this) {
        ActivityMode.sepeda => 'Gowes',
        ActivityMode.lari => 'Lari',
        ActivityMode.jalan => 'Jalan',
        ActivityMode.motor => 'Motoran',
        ActivityMode.mobil => 'Berkendara',
      };

  String get description => switch (this) {
        ActivityMode.sepeda => 'Gowes santai sampai latihan jarak jauh',
        ActivityMode.lari => 'Lari jalanan, tempo, dan interval',
        ActivityMode.jalan => 'Jalan santai dan langkah harian',
        ActivityMode.motor => 'Perjalanan motor dan estimasi BBM',
        ActivityMode.mobil => 'Perjalanan mobil dan estimasi BBM',
      };

  bool get isVehicle =>
      this == ActivityMode.motor || this == ActivityMode.mobil;

  /// Perkiraan MET untuk estimasi kalori di semua mode gerak.
  double get met => switch (this) {
        ActivityMode.sepeda => 8.0,
        ActivityMode.lari => 9.8,
        ActivityMode.jalan => 3.5,
        ActivityMode.motor => 2.0,
        ActivityMode.mobil => 1.4,
      };

  /// Perkiraan konsumsi BBM kendaraan.
  double get fuelKmPerLiter => switch (this) {
        ActivityMode.motor => 40,
        ActivityMode.mobil => 12,
        _ => 0,
      };

  double caloriesFor({
    required double weightKg,
    required int durationSeconds,
  }) {
    if (durationSeconds <= 0) return 0;
    return met * weightKg * durationSeconds / 3600;
  }

  double fuelLitersFor(double distanceMeters) {
    if (!isVehicle) return 0;
    return distanceMeters / 1000 / fuelKmPerLiter;
  }

  double estimatedStepsFor(double distanceMeters) {
    return switch (this) {
      ActivityMode.lari => distanceMeters / 0.9,
      ActivityMode.jalan => distanceMeters / 0.75,
      ActivityMode.sepeda => distanceMeters / 2.2,
      ActivityMode.motor => distanceMeters / 4.5,
      ActivityMode.mobil => distanceMeters / 6.0,
    };
  }
}

ActivityMode activityModeFromLabel(String label) {
  for (final mode in ActivityMode.values) {
    if (mode.label.toLowerCase() == label.trim().toLowerCase()) return mode;
  }
  return ActivityMode.sepeda;
}
