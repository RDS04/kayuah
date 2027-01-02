import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppUpdateInfo {
  final String version;
  final String notes;
  final String? apkUrl;
  final String releaseUrl;
  final bool forceUpdate;

  const AppUpdateInfo({
    required this.version,
    required this.notes,
    required this.apkUrl,
    required this.releaseUrl,
    this.forceUpdate = false,
  });
}

/// Layanan cek update aplikasi Kayuah melalui GitHub Releases / version.json
/// serta pengunduhan & pemasangan langsung APK pembaruan di Android.
class AppUpdateService extends ChangeNotifier {
  AppUpdateService._();
  static final AppUpdateService instance = AppUpdateService._();

  static const String currentVersion = '1.7.0';
  static const String _releasesApi =
      'https://api.github.com/repos/RDS04/kayuah/releases/latest';
  static const String _versionJsonUrl =
      'https://raw.githubusercontent.com/RDS04/kayuah/main/version.json';

  static const MethodChannel _updateChannel =
      MethodChannel('com.kayuh.kayuh/update');
  static const MethodChannel _oauthChannel =
      MethodChannel('com.kayuh.kayuh/oauth');

  bool checking = false;
  bool downloading = false;
  double downloadProgress = 0.0;
  bool dismissedBanner = false;
  AppUpdateInfo? availableUpdate;
  String? statusMessage;
  String? errorMessage;

  bool get hasUpdate => availableUpdate != null;

  void dismissBanner() {
    dismissedBanner = true;
    notifyListeners();
  }

  Future<void> checkForUpdate({bool silent = false}) async {
    if (checking || downloading) return;
    checking = true;
    if (!silent) {
      statusMessage = 'Memeriksa pembaruanâ€¦';
      errorMessage = null;
    }
    notifyListeners();

    try {
      AppUpdateInfo? found = await _fetchFromGithubReleases();
      found ??= await _fetchFromVersionJson();

      if (found != null && _isNewerVersion(found.version, currentVersion)) {
        availableUpdate = found;
        dismissedBanner = false;
        statusMessage = 'Update tersedia: v${found.version}';
        errorMessage = null;
        unawaited(_notifyBackgroundUpdate(found));
      } else {
        availableUpdate = null;
        if (!silent) {
          statusMessage = 'Aplikasi sudah versi terbaru (v$currentVersion).';
          errorMessage = null;
        }
      }
    } catch (_) {
      if (!silent) {
        errorMessage = 'Gagal memeriksa update. Pastikan internet aktif.';
        statusMessage = null;
      }
    } finally {
      checking = false;
      notifyListeners();
    }
  }

  Future<AppUpdateInfo?> _fetchFromGithubReleases() async {
    try {
      final resp = await http.get(
        Uri.parse(_releasesApi),
        headers: const {'Accept': 'application/vnd.github+json'},
      ).timeout(const Duration(seconds: 7));
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final rawTag = (data['tag_name'] as String?) ?? '';
      final version = rawTag.replaceFirst(RegExp(r'^[vV]'), '').trim();
      if (version.isEmpty) return null;

      String? apkUrl;
      final assets = (data['assets'] as List?) ?? const [];
      for (final raw in assets) {
        final asset = Map<String, dynamic>.from(raw as Map);
        final name = (asset['name'] as String? ?? '').toLowerCase();
        if (name.endsWith('.apk')) {
          apkUrl = asset['browser_download_url'] as String?;
          break;
        }
      }
      return AppUpdateInfo(
        version: version,
        notes: _sanitizeUpdateNotes(data['body'] as String?),
        apkUrl: apkUrl,
        releaseUrl: (data['html_url'] as String?) ??
            'https://github.com/RDS04/kayuah/releases',
      );
    } catch (_) {
      return null;
    }
  }

  static String _sanitizeUpdateNotes(String? raw) {
    const fallback = 'Pembaruan performa dan perbaikan fitur terbaru.';
    if (raw == null || raw.trim().isEmpty) return fallback;
    // Hapus nama file kode (mis. app_update_service.dart, pubspec.yaml, dsb.)
    final cleanedLines = raw
        .split('\n')
        .map((line) {
          var s = line
              .replaceAll(
                RegExp(
                  r'\b[\w./\\-]+\.(dart|kt|kts|yaml|yml|json|xml|plist|gradle|md)\b',
                  caseSensitive: false,
                ),
                '',
              )
              .replaceAll(RegExp(r'\s+di\s+dan\s+', caseSensitive: false), ' ')
              .replaceAll(RegExp(r'\s{2,}'), ' ')
              .trim();
          s = s
              .replaceAll(
                RegExp(r'\b(di|pada|dan)\s*$', caseSensitive: false),
                '',
              )
              .trim();
          return s;
        })
        .where((line) => line.isNotEmpty)
        .toList();
    final result = cleanedLines.join('\n').trim();
    return result.isEmpty ? fallback : result;
  }

  Future<AppUpdateInfo?> _fetchFromVersionJson() async {
    try {
      final resp = await http
          .get(Uri.parse(_versionJsonUrl))
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final version = (data['version'] as String? ?? '')
          .replaceFirst(RegExp(r'^[vV]'), '')
          .trim();
      if (version.isEmpty) return null;
      final minSupported = (data['min_supported_version'] as String? ?? '')
          .replaceFirst(RegExp(r'^[vV]'), '')
          .trim();
      final force = data['force_update'] == true ||
          (minSupported.isNotEmpty &&
              _isNewerVersion(minSupported, currentVersion));
      return AppUpdateInfo(
        version: version,
        notes: _sanitizeUpdateNotes(data['notes'] as String?),
        apkUrl: data['apkUrl'] as String?,
        releaseUrl: (data['releaseUrl'] as String?) ??
            'https://github.com/RDS04/kayuah/releases',
        forceUpdate: force,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _notifyBackgroundUpdate(AppUpdateInfo update) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      const key = 'last_notified_update_version';
      if (prefs.getString(key) == update.version) return;
      await prefs.setString(key, update.version);
      await _updateChannel.invokeMethod<bool>('showUpdateNotification', {
        'title': 'Update Baru Kayuah v${update.version}',
        'body': update.notes.isNotEmpty
            ? update.notes
            : 'Versi terbaru aplikasi Kayuah tersedia. Ketuk untuk memperbarui.',
      });
    } catch (_) {}
  }

  Future<void> downloadAndInstallUpdate() async {
    final update = availableUpdate;
    if (update == null || downloading) return;

    if (update.apkUrl == null ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      await _oauthChannel.invokeMethod<void>(
        'launchUrl',
        {'url': update.releaseUrl},
      );
      return;
    }

    downloading = true;
    downloadProgress = 0.0;
    errorMessage = null;
    statusMessage = 'Mengunduh v${update.version}â€¦';
    notifyListeners();

    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(update.apkUrl!));
      final response = await client.send(request);
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }
      final total = response.contentLength ?? 0;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/kayuah_update_${update.version}.apk');
      final sink = file.openWrite();
      var received = 0;

      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          downloadProgress = (received / total).clamp(0.0, 1.0);
          notifyListeners();
        }
      }
      await sink.close();
      statusMessage = 'Membuka pemasang APKâ€¦';
      downloading = false;
      notifyListeners();

      await _updateChannel.invokeMethod<bool>(
        'installApk',
        {'path': file.path},
      );
    } catch (e) {
      downloading = false;
      errorMessage = 'Gagal mengunduh update: $e';
      notifyListeners();
    } finally {
      client.close();
    }
  }

  static bool _isNewerVersion(String remote, String current) {
    final rParts = remote
        .split(RegExp(r'[.+\-]'))
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final cParts = current
        .split(RegExp(r'[.+\-]'))
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final len = rParts.length > cParts.length ? rParts.length : cParts.length;
    for (var i = 0; i < len; i++) {
      final r = i < rParts.length ? rParts[i] : 0;
      final c = i < cParts.length ? cParts[i] : 0;
      if (r > c) return true;
      if (r < c) return false;
    }
    return false;
  }
}
