import 'package:flutter_test/flutter_test.dart';
import 'package:kayuh/kayuh.dart';


void main() {
  group('Formatters', () {
    test('formatDistance memformat meter dan kilometer', () {
      expect(formatDistance(450), '450 m');
      expect(formatDistance(1500), '1,50 km');
    });

    test('formatDuration memformat menit dan jam', () {
      expect(formatDuration(95), '01:35');
      expect(formatDuration(3665), '1:01:05');
    });
  });

  group('ActivityMode', () {
    test('nilai dasar mode tersedia', () {
      expect(ActivityMode.values.length, 5);
      expect(ActivityMode.sepeda.label, isNotEmpty);
    });
  });
}
