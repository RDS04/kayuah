String _decimal(double value, int digits) =>
    value.toStringAsFixed(digits).replaceAll('.', ',');

String formatDistance(double meters) {
  if (meters < 1000) return '${meters.toStringAsFixed(0)} m';
  return '${_decimal(meters / 1000, 2)} km';
}

String formatKm(double km, {int digits = 1}) => '${_decimal(km, digits)} km';

String formatDuration(int totalSeconds) {
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  final s = totalSeconds % 60;
  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');
  if (h > 0) return '$h:$mm:$ss';
  return '$mm:$ss';
}

String formatDurationLong(int totalSeconds) {
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  if (h > 0) return '$h jam $m mnt';
  if (m > 0) return '$m mnt';
  return '$totalSeconds dtk';
}

String formatSpeed(double kmh) => '${_decimal(kmh, 1)} km/j';

String formatPace(double secondsPerKm) {
  if (secondsPerKm <= 0 || !secondsPerKm.isFinite) return '-';
  final total = secondsPerKm.round();
  return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')} /km';
}

String formatNumber(num value) {
  final text = value.round().abs().toString();
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < text.length; i++) {
    if (i > 0 && (text.length - i) % 3 == 0) buffer.write('.');
    buffer.write(text[i]);
  }
  return buffer.toString();
}

String formatDecimal(num value, {int digits = 1}) =>
    _decimal(value.toDouble(), digits);

const monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const monthShortNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const weekdayNames = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

String formatDate(DateTime dt) =>
    '${dt.day} ${monthNames[dt.month - 1]} ${dt.year}';

String formatDateTime(DateTime dt) {
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '${dt.day} ${monthShortNames[dt.month - 1]} ${dt.year} · $hh.$mm';
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

DateTime mondayOf(DateTime dt) {
  final day = dateOnly(dt);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}
