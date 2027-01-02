import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity.dart';

class AuthUser {
  final int id;
  final String name;
  final String email;

  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
  });

  factory AuthUser.fromMap(Map<String, dynamic> map) {
    return AuthUser(
      id: (map['id'] as num?)?.toInt() ?? 0,
      name: (map['name'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
    );
  }
}

/// Menghubungkan layar Sign Up & Login ke API server MySQL (`kayuah`).
class AuthService {
  const AuthService();

  static const String _tokenPrefsKey = 'kayuah_api_token';

  static Future<String?> getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final t = prefs.getString(_tokenPrefsKey);
      return (t != null && t.isNotEmpty) ? t : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveToken(dynamic rawToken) async {
    if (rawToken is! String || rawToken.trim().isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenPrefsKey, rawToken.trim());
    } catch (_) {}
  }

  static Future<void> clearToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenPrefsKey);
    } catch (_) {}
  }

  Future<Map<String, String>> _authHeaders({bool jsonContent = false}) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (jsonContent) {
      headers['Content-Type'] = 'application/json';
    }
    final token = await getToken();
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<void> logout({required String baseUrl}) async {
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final token = await getToken();
    if (token != null && cleanBase.isNotEmpty) {
      try {
        await http
            .post(
              Uri.parse('$cleanBase/api/logout'),
              headers: {
                'Accept': 'application/json',
                'Authorization': 'Bearer $token',
              },
            )
            .timeout(const Duration(seconds: 5));
      } catch (_) {}
    }
    await clearToken();
  }

  Future<AuthUser> signUp({
    required String baseUrl,
    required String name,
    required String email,
    required String password,
  }) async {
    return _post(
      baseUrl: baseUrl,
      path: '/api/signup',
      body: {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
      },
    );
  }

  Future<AuthUser> login({
    required String baseUrl,
    required String email,
    required String password,
  }) async {
    return _post(
      baseUrl: baseUrl,
      path: '/api/login',
      body: {
        'email': email.trim().toLowerCase(),
        'password': password,
      },
    );
  }

  Future<AuthUser> loginWithGoogleCode({
    required String baseUrl,
    required String code,
    required String redirectUri,
  }) async {
    return _post(
      baseUrl: baseUrl,
      path: '/api/auth/google/exchange',
      body: {
        'code': code,
        'redirectUri': redirectUri,
      },
    );
  }

  Future<AuthUser?> pollGoogleStatus({
    required String baseUrl,
    required String state,
  }) async {
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse(
      '$cleanBase/api/auth/google/status?state=${Uri.encodeQueryComponent(state)}',
    );
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 6));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['status'] == 'done' && data['user'] is Map) {
        await _saveToken(data['token']);
        return AuthUser.fromMap(
          Map<String, dynamic>.from(data['user'] as Map),
        );
      }
      if (data['status'] == 'error') {
        throw Exception(
          (data['message'] as String?) ?? 'Login Google gagal.',
        );
      }
      return null;
    } on TimeoutException {
      return null;
    }
  }

  Future<AuthUser> _post({
    required String baseUrl,
    required String path,
    required Map<String, dynamic> body,
  }) async {
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleanBase$path');

    try {
      final response = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data['ok'] == true &&
          data['user'] is Map) {
        await _saveToken(data['token']);
        return AuthUser.fromMap(
          Map<String, dynamic>.from(data['user'] as Map),
        );
      }

      throw Exception(
        (data['message'] as String?) ??
            'Permintaan gagal (${response.statusCode}).',
      );
    } on TimeoutException {
      throw Exception(
        'Server MySQL tidak merespons. Pastikan server berjalan di $cleanBase',
      );
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      if (msg.contains('SocketException') ||
          msg.contains('ClientException') ||
          msg.contains('Failed host lookup')) {
        throw Exception(
          'Tidak bisa terhubung ke server MySQL ($cleanBase). Jalankan server/start_server.ps1 dan cek URL server.',
        );
      }
      throw Exception(msg);
    }
  }

  /// Simpan aktivitas ke database MySQL (`kayuah.activities`) untuk akun aktif.
  Future<void> saveActivity({
    required String baseUrl,
    required int userId,
    required ActivityModel activity,
    double weightKg = 70,
  }) async {
    if (userId <= 0) return;
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleanBase/api/activities');
    var maxElevationM = 0;
    for (final pt in activity.points) {
      if (pt.elevation > maxElevationM) {
        maxElevationM = pt.elevation.round();
      }
    }
    try {
      await http
          .post(
            uri,
            headers: await _authHeaders(jsonContent: true),
            body: jsonEncode({
              'userId': userId,
              'title': activity.title,
              'sportType': activity.sportType,
              'startTime': activity.startTime.toIso8601String(),
              'durationSeconds': activity.durationSeconds,
              'distanceMeters': activity.distanceMeters,
              'avgSpeedKmh': activity.avgSpeedKmh,
              'maxSpeedKmh': activity.maxSpeedKmh,
              'elevationGainMeters': activity.elevationGainMeters,
              'stoppedSeconds': activity.stoppedSeconds,
              'source': activity.source,
              'calories': activity.caloriesForWeight(weightKg).round(),
              'maxElevationM': maxElevationM,
              'pointsJson': jsonEncode(
                activity.points.map((e) => e.toMap()).toList(),
              ),
            }),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // Tetap aman secara offline; data lokal sudah tersimpan di SQLite.
    }
  }

  /// Hapus aktivitas dari database MySQL (`kayuah.activities`) untuk akun aktif.
  Future<void> deleteActivity({
    required String baseUrl,
    required int userId,
    required ActivityModel activity,
  }) async {
    if (userId <= 0) return;
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse(
      '$cleanBase/api/activities?userId=$userId'
      '&title=${Uri.encodeQueryComponent(activity.title)}'
      '&startTime=${Uri.encodeQueryComponent(activity.startTime.toIso8601String())}',
    );
    try {
      await http
          .delete(uri, headers: await _authHeaders())
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
  }

  /// Ambil seluruh aktivitas milik akun dari MySQL (`kayuah.activities`).
  Future<List<ActivityModel>> fetchActivities({
    required String baseUrl,
    required int userId,
  }) async {
    if (userId <= 0) return const [];
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleanBase/api/activities?userId=$userId');
    try {
      final response = await http
          .get(uri, headers: await _authHeaders())
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return const [];
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['ok'] != true || data['activities'] is! List) return const [];
      final rows = data['activities'] as List;
      return rows.map((raw) {
        final m = Map<String, dynamic>.from(raw as Map);
        final ptsRaw = jsonDecode((m['points_json'] as String?) ?? '[]') as List;
        return ActivityModel(
          title: (m['title'] as String?) ?? 'Aktivitas',
          sportType: (m['sport_type'] as String?) ?? 'Sepeda',
          startTime: DateTime.tryParse((m['start_time'] as String?) ?? '') ??
              DateTime.now(),
          durationSeconds: (m['duration_seconds'] as num?)?.toInt() ?? 0,
          distanceMeters: (m['distance_meters'] as num?)?.toDouble() ?? 0,
          avgSpeedKmh: (m['avg_speed_kmh'] as num?)?.toDouble() ?? 0,
          maxSpeedKmh: (m['max_speed_kmh'] as num?)?.toDouble() ?? 0,
          elevationGainMeters:
              (m['elevation_gain_meters'] as num?)?.toDouble() ?? 0,
          stoppedSeconds: (m['stopped_seconds'] as num?)?.toInt() ?? 0,
          source: (m['source'] as String?) ?? 'manual',
          points: ptsRaw
              .map((p) => TrackPoint.fromMap(Map<String, dynamic>.from(p as Map)))
              .toList(),
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Simpan area peta unduhan milik akun ke MySQL (`kayuah.offline_maps`).
  Future<void> saveOfflineMap({
    required String baseUrl,
    required int userId,
    required String areaId,
    required String name,
    required String detail,
    required double sizeMb,
    required DateTime downloadedAt,
  }) async {
    if (userId <= 0) return;
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleanBase/api/offline-maps');
    try {
      await http
          .post(
            uri,
            headers: await _authHeaders(jsonContent: true),
            body: jsonEncode({
              'userId': userId,
              'areaId': areaId,
              'name': name,
              'detail': detail,
              'sizeMb': sizeMb,
              'downloadedAt': downloadedAt.toIso8601String(),
            }),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
  }

  /// Ambil daftar area peta tersimpan milik akun dari MySQL (`kayuah.offline_maps`).
  Future<List<Map<String, dynamic>>> fetchOfflineMaps({
    required String baseUrl,
    required int userId,
  }) async {
    if (userId <= 0) return const [];
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleanBase/api/offline-maps?userId=$userId');
    try {
      final response = await http
          .get(uri, headers: await _authHeaders())
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return const [];
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['ok'] != true || data['maps'] is! List) return const [];
      return (data['maps'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Hapus area peta tersimpan milik akun dari MySQL (`kayuah.offline_maps`).
  Future<void> deleteOfflineMap({
    required String baseUrl,
    required int userId,
    required String areaId,
  }) async {
    if (userId <= 0) return;
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse(
      '$cleanBase/api/offline-maps?userId=$userId&areaId=${Uri.encodeQueryComponent(areaId)}',
    );
    try {
      await http
          .delete(uri, headers: await _authHeaders())
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
  }

  /// Ambil jumlah Mengikuti/Pengikut dan daftar akun lain dari MySQL (`kayuah.user_follows`).
  Future<Map<String, dynamic>?> fetchFollowProfile({
    required String baseUrl,
    required int userId,
  }) async {
    if (userId <= 0) return null;
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleanBase/api/profile/follows?userId=$userId');
    try {
      final response = await http
          .get(uri, headers: await _authHeaders())
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['ok'] != true) return null;
      return data;
    } catch (_) {
      return null;
    }
  }

  /// Ikuti / batal ikuti akun lain di MySQL (`kayuah.user_follows`).
  Future<Map<String, dynamic>?> toggleFollowUser({
    required String baseUrl,
    required int followerId,
    required int followingId,
  }) async {
    if (followerId <= 0 || followingId <= 0 || followerId == followingId) {
      return null;
    }
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleanBase/api/profile/follow');
    try {
      final response = await http
          .post(
            uri,
            headers: await _authHeaders(jsonContent: true),
            body: jsonEncode({
              'followerId': followerId,
              'followingId': followingId,
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['ok'] != true) return null;
      return data;
    } catch (_) {
      return null;
    }
  }

  /// Ambil daftar pesan notifikasi akun dari MySQL (`kayuah.user_messages`).
  Future<Map<String, dynamic>?> fetchMessages({
    required String baseUrl,
    required int userId,
  }) async {
    if (userId <= 0) return null;
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleanBase/api/messages?userId=$userId');
    try {
      final response = await http
          .get(uri, headers: await _authHeaders())
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['ok'] != true) return null;
      return data;
    } catch (_) {
      return null;
    }
  }

  /// Simpan satu pesan aktivitas/notifikasi ke MySQL (`kayuah.user_messages`).
  Future<void> saveMessage({
    required String baseUrl,
    required int userId,
    required String type,
    required String title,
    required String body,
  }) async {
    if (userId <= 0) return;
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleanBase/api/messages');
    try {
      await http
          .post(
            uri,
            headers: await _authHeaders(jsonContent: true),
            body: jsonEncode({
              'userId': userId,
              'type': type,
              'title': title,
              'body': body,
            }),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
  }

  /// Tandai semua pesan sudah dibaca di MySQL (`kayuah.user_messages`).
  Future<void> markMessagesRead({
    required String baseUrl,
    required int userId,
  }) async {
    if (userId <= 0) return;
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleanBase/api/messages/read');
    try {
      await http
          .post(
            uri,
            headers: await _authHeaders(jsonContent: true),
            body: jsonEncode({'userId': userId}),
          )
          .timeout(const Duration(seconds: 6));
    } catch (_) {}
  }

  static const String defaultWebBaseUrl = String.fromEnvironment(
    'WEB_BASE_URL',
    defaultValue: 'https://kayuah.paradiseofmath.com',
  );

  /// URL website Laravel produksi (`https://kayuah.paradiseofmath.com`).
  static String resolveWebBaseUrl(String apiBaseUrl) {
    final override = defaultWebBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (override.isNotEmpty) return override;
    final clean = apiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final parsed = Uri.tryParse(clean);
    if (parsed == null || parsed.host.isEmpty) {
      return 'https://kayuah.paradiseofmath.com';
    }
    final port = parsed.hasPort && parsed.port != 3000 ? parsed.port : 8000;
    return parsed.replace(port: port, path: '').toString().replaceAll(RegExp(r'/+$'), '');
  }

  /// Buat token SSO sekali pakai untuk login otomatis ke website Laravel.
  Future<String?> createWebSsoToken({
    required String baseUrl,
    required int userId,
  }) async {
    if (userId <= 0) return null;
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleanBase/api/web-sso-token');
    try {
      final response = await http
          .post(
            uri,
            headers: await _authHeaders(jsonContent: true),
            body: jsonEncode({'userId': userId}),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['ok'] == true && data['token'] is String) {
          return data['token'] as String;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Buka website KAYUAH di browser dan login otomatis menggunakan token SSO.
  Future<bool> openWebDashboard({
    required String apiBaseUrl,
    required int userId,
  }) async {
    final webBase = resolveWebBaseUrl(apiBaseUrl);
    final token = await createWebSsoToken(baseUrl: apiBaseUrl, userId: userId);
    final targetUrl = (token != null && token.isNotEmpty)
        ? '$webBase/sso-login?token=${Uri.encodeQueryComponent(token)}'
        : '$webBase/login';
    const channel = MethodChannel('com.kayuh.kayuh/oauth');
    try {
      await channel.invokeMethod<void>('launchUrl', {'url': targetUrl});
      return token != null && token.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
