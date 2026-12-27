import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../models/activity_mode.dart';

class HourlyWeather {
  final DateTime time;
  final double temperatureC;
  final int rainChancePercent;
  final int weatherCode;

  const HourlyWeather({
    required this.time,
    required this.temperatureC,
    required this.rainChancePercent,
    required this.weatherCode,
  });
}

class WeatherInfo {
  final String locationName;
  final double temperatureC;
  final double apparentTemperatureC;
  final int humidityPercent;
  final double windKmh;
  final int rainChancePercent;
  final double uvIndex;
  final int weatherCode;
  final List<HourlyWeather> hourly;
  final DateTime fetchedAt;

  const WeatherInfo({
    required this.locationName,
    required this.temperatureC,
    required this.apparentTemperatureC,
    required this.humidityPercent,
    required this.windKmh,
    required this.rainChancePercent,
    required this.uvIndex,
    required this.weatherCode,
    required this.hourly,
    required this.fetchedAt,
  });

  String get conditionLabel => weatherCodeLabel(weatherCode);

  String adviceFor(ActivityMode mode) {
    if (rainChancePercent >= 70) {
      return mode.isVehicle
          ? 'Hujan kemungkinan besar. Berkendara pelan, jaga jarak, dan waspadai jalan licin.'
          : 'Hujan kemungkinan besar. Lebih aman tunda berangkat atau siapkan jas hujan.';
    }
    if (rainChancePercent >= 45) {
      return 'Ada peluang hujan. Bawa jas hujan tipis dan pilih rute yang mudah berteduh.';
    }
    if (windKmh >= 30 && mode == ActivityMode.sepeda) {
      return 'Angin cukup kencang untuk sepeda. Pegang stang mantap dan kurangi kecepatan di jalan terbuka.';
    }
    if (uvIndex >= 8) {
      return 'UV tinggi. Pakai tabir surya, kacamata, dan bawa air lebih banyak.';
    }
    if (temperatureC >= 33) {
      return 'Cuaca panas. Bawa air cukup dan berhenti minum sebelum haus berat.';
    }
    return switch (mode) {
      ActivityMode.sepeda => 'Cuaca bersahabat untuk gowes. Tetap bawa air dan cek tekanan ban.',
      ActivityMode.lari => 'Cuaca bersahabat untuk lari. Pemanasan dulu dan jaga ritme napas.',
      ActivityMode.jalan => 'Cuaca bersahabat untuk jalan. Nikmati langkahmu.',
      ActivityMode.motor => 'Cuaca bersahabat untuk motoran. Tetap pakai helm dan sarung tangan.',
      ActivityMode.mobil => 'Cuaca bersahabat untuk berkendara. Tetap jaga jarak aman.',
    };
  }
}

String weatherCodeLabel(int code) {
  return switch (code) {
    0 => 'Cerah',
    1 => 'Sebagian cerah',
    2 => 'Berawan sebagian',
    3 => 'Berawan',
    45 || 48 => 'Berkabut',
    51 || 53 || 55 => 'Gerimis',
    56 || 57 => 'Gerimis dingin',
    61 => 'Hujan ringan',
    63 => 'Hujan',
    65 => 'Hujan lebat',
    66 || 67 => 'Hujan dingin',
    71 || 73 || 75 || 77 => 'Salju',
    80 => 'Hujan lokal ringan',
    81 => 'Hujan lokal',
    82 => 'Hujan lokal lebat',
    85 || 86 => 'Salju lokal',
    95 => 'Badai petir',
    96 || 99 => 'Badai petir dan hujan es',
    _ => 'Cuaca berubah',
  };
}

/// Cuaca berbasis lokasi GPS saat ini dari Open-Meteo (gratis, tanpa API key).
///
/// Fitur ini membutuhkan internet. Perekaman GPS, peta offline, rekor,
/// dan statistik tetap berjalan offline.
class WeatherService {
  final http.Client _client;

  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  static const double padangLat = -0.9492;
  static const double padangLng = 100.3543;

  Future<WeatherInfo> fetchCurrentLocationWeather() async {
    final pos = await _resolvePosition();
    if (pos == null) {
      return fetchForLocation(
        lat: padangLat,
        lng: padangLng,
        locationName: 'Padang',
      );
    }
    final cityName = await _reverseGeocodeCity(pos.latitude, pos.longitude);
    return fetchForLocation(
      lat: pos.latitude,
      lng: pos.longitude,
      locationName: cityName ?? 'Lokasi Saat Ini',
    );
  }

  Future<WeatherInfo> fetchPadang() => fetchForLocation(
        lat: padangLat,
        lng: padangLng,
        locationName: 'Padang',
      );

  Future<WeatherInfo> fetchForLocation({
    required double lat,
    required double lng,
    String locationName = 'Lokasi Saat Ini',
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '$lat',
      'longitude': '$lng',
      'current':
          'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m',
      'hourly':
          'temperature_2m,precipitation_probability,weather_code,uv_index',
      'forecast_days': '2',
      'timezone': 'auto',
    });

    final response = await _client.get(uri).timeout(
          const Duration(seconds: 12),
        );
    if (response.statusCode != 200) {
      throw Exception('Layanan cuaca menjawab ${response.statusCode}.');
    }

    final root = jsonDecode(response.body) as Map<String, dynamic>;
    final current = root['current'] as Map<String, dynamic>? ?? {};
    final hourlyRaw = root['hourly'] as Map<String, dynamic>? ?? {};
    final times = (hourlyRaw['time'] as List? ?? const [])
        .map((e) => DateTime.parse(e as String))
        .toList();
    final temps = _doubleList(hourlyRaw['temperature_2m']);
    final rain = _doubleList(hourlyRaw['precipitation_probability']);
    final codes = _doubleList(hourlyRaw['weather_code']);
    final uv = _doubleList(hourlyRaw['uv_index']);

    final now = DateTime.now();
    var currentIndex = 0;
    for (var i = 0; i < times.length; i++) {
      if (!times[i].isAfter(now)) currentIndex = i;
    }

    final hourly = <HourlyWeather>[];
    for (var i = currentIndex; i < times.length && hourly.length < 6; i++) {
      hourly.add(
        HourlyWeather(
          time: times[i],
          temperatureC: i < temps.length ? temps[i] : 0,
          rainChancePercent: i < rain.length ? rain[i].round() : 0,
          weatherCode: i < codes.length ? codes[i].round() : 0,
        ),
      );
    }

    return WeatherInfo(
      locationName: locationName,
      temperatureC: _asDouble(current['temperature_2m']),
      apparentTemperatureC: _asDouble(current['apparent_temperature']),
      humidityPercent: _asDouble(current['relative_humidity_2m']).round(),
      windKmh: _asDouble(current['wind_speed_10m']),
      rainChancePercent:
          currentIndex < rain.length ? rain[currentIndex].round() : 0,
      uvIndex: currentIndex < uv.length ? uv[currentIndex] : 0,
      weatherCode: _asDouble(current['weather_code']).round(),
      hourly: hourly,
      fetchedAt: now,
    );
  }

  List<double> _doubleList(Object? value) {
    if (value is! List) return const [];
    return value.map(_asDouble).toList();
  }

  double _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  Future<Position?> _resolvePosition() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return await Geolocator.getLastKnownPosition();

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return await Geolocator.getLastKnownPosition();
      }

      try {
        return await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 8),
          ),
        );
      } catch (_) {
        return await Geolocator.getLastKnownPosition();
      }
    } catch (_) {
      return null;
    }
  }

  Future<String?> _reverseGeocodeCity(double lat, double lng) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': '$lat',
        'lon': '$lng',
        'accept-language': 'id',
      });
      final response = await _client.get(
        uri,
        headers: const {'User-Agent': 'com.kayuh.app'},
      ).timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) return null;
      final address = data['address'];
      if (address is Map<String, dynamic>) {
        for (final key in const [
          'city',
          'town',
          'municipality',
          'county',
          'village',
          'suburb',
          'state_district',
          'state',
        ]) {
          final value = address[key]?.toString().trim();
          if (value != null && value.isNotEmpty) {
            return value
                .replaceFirst(
                  RegExp(r'^(Kota|Kabupaten)\s+', caseSensitive: false),
                  '',
                )
                .trim();
          }
        }
      }
      final name = data['name']?.toString().trim();
      return (name != null && name.isNotEmpty) ? name : null;
    } catch (_) {
      return null;
    }
  }
}
