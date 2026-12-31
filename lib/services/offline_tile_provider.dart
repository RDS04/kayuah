import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'database_helper.dart';
import 'mapbox_config.dart';

/// TileProvider offline-first untuk peta Kayuh:
/// 1. Cek cache memori & SQLite (`kayuh.db` tabel `map_tiles`).
/// 2. Jika belum ada, unduh dari jaringan lalu simpan ke database lokal.
/// 3. Jika sedang offline/tanpa sinyal, kembalikan tile netral tanpa error.
class KayuhOfflineTileProvider extends TileProvider {
  KayuhOfflineTileProvider._();
  static final KayuhOfflineTileProvider instance = KayuhOfflineTileProvider._();

  static final LinkedHashMap<String, Uint8List> _memCache =
      LinkedHashMap<String, Uint8List>();
  static const int _maxMemEntries = 600;
  static const String _prefStyleKey = 'mapbox_cached_style_id';
  static Future<void>? _styleSyncFuture;

  /// Hapus cache tile lama di SQLite bila style Mapbox berubah
  /// agar tile OpenStreetMap / style lama tidak terus muncul.
  static Future<void> ensureStyleCacheSynced() {
    return _styleSyncFuture ??= _syncStyleCache();
  }

  static Future<void> _syncStyleCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final activeStyle = MapboxConfig.hasToken
          ? MapboxConfig.customStyleId
          : 'osm-default';
      final savedStyle = prefs.getString(_prefStyleKey);
      if (savedStyle != activeStyle) {
        _memCache.clear();
        await DatabaseHelper.instance.clearAllMapTiles();
        await prefs.setString(_prefStyleKey, activeStyle);
      }
    } catch (_) {}
  }

  /// PNG transparan 1x1 valid agar flutter_map tidak error saat offline.
  static final Uint8List _offlineFallbackPng = Uint8List.fromList(const [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);

  static void putInMemory(String key, Uint8List bytes) {
    if (_memCache.length >= _maxMemEntries) {
      _memCache.remove(_memCache.keys.first);
    }
    _memCache[key] = bytes;
  }

  /// Konversi koordinat lat/lng ke nomor tile Slippy Map (OSM).
  static ({int x, int y}) latLngToTile(double lat, double lng, int zoom) {
    final n = math.pow(2, zoom).toDouble();
    final x = ((lng + 180.0) / 360.0 * n).floor().clamp(0, n.toInt() - 1);
    final latRad = lat * math.pi / 180.0;
    final y = ((1.0 -
                math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi) /
            2.0 *
            n)
        .floor()
        .clamp(0, n.toInt() - 1);
    return (x: x, y: y);
  }

  /// Daftar koordinat tile `(z, x, y)` di sekitar titik pusat.
  static List<({int z, int x, int y})> tilesForArea({
    required double lat,
    required double lng,
    required List<int> zooms,
  }) {
    final result = <({int z, int x, int y})>[];
    for (final z in zooms) {
      final center = latLngToTile(lat, lng, z);
      final radius = z <= 13 ? 2 : 3;
      final maxTile = math.pow(2, z).toInt() - 1;
      for (var dx = -radius; dx <= radius; dx++) {
        for (var dy = -radius; dy <= radius; dy++) {
          final tx = (center.x + dx).clamp(0, maxTile);
          final ty = (center.y + dy).clamp(0, maxTile);
          result.add((z: z, x: tx, y: ty));
        }
      }
    }
    return result;
  }

  /// Unduh satu tile OSM dan simpan ke database lokal (`map_tiles`).
  static Future<int> downloadAndStoreTile({
    required int z,
    required int x,
    required int y,
    required String areaId,
  }) async {
    await ensureStyleCacheSynced();
    final key = 'mb:${MapboxConfig.customStyleId}:$z/$x/$y';
    final cached = await DatabaseHelper.instance.getMapTile(z, x, y);
    if (cached != null) {
      putInMemory(key, cached);
      return cached.length;
    }

    final url = MapboxConfig.tileDownloadUrl(z, x, y);
    final response = await http
        .get(Uri.parse(url), headers: {'User-Agent': 'com.kayuh.app/1.0'})
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
      final bytes = response.bodyBytes;
      putInMemory(key, bytes);
      await DatabaseHelper.instance.saveMapTile(
        z: z,
        x: x,
        y: y,
        bytes: bytes,
        areaId: areaId,
      );
      return bytes.length;
    }
    return 0;
  }

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    final url = getTileUrl(coordinates, options);
    final cacheable =
        url.contains(MapboxConfig.customStyleId) ||
            url.contains('api.mapbox.com/styles/v1/mapbox/streets-v12') ||
            url.contains('openstreetmap.org');
    return _OfflineTileImageProvider(
      url: url,
      z: coordinates.z,
      x: coordinates.x,
      y: coordinates.y,
      useSqlite: cacheable,
    );
  }
}

class _OfflineTileImageProvider
    extends ImageProvider<_OfflineTileImageProvider> {
  const _OfflineTileImageProvider({
    required this.url,
    required this.z,
    required this.x,
    required this.y,
    required this.useSqlite,
  });

  final String url;
  final int z;
  final int x;
  final int y;
  final bool useSqlite;

  String get _cacheKey =>
      useSqlite ? 'mb:${MapboxConfig.customStyleId}:$z/$x/$y' : url;

  @override
  Future<_OfflineTileImageProvider> obtainKey(
    ImageConfiguration configuration,
  ) =>
      Future.value(this);

  @override
  ImageStreamCompleter loadImage(
    _OfflineTileImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(decode),
      scale: 1.0,
    );
  }

  Future<ui.Codec> _loadAsync(ImageDecoderCallback decode) async {
    if (useSqlite) {
      await KayuhOfflineTileProvider.ensureStyleCacheSynced();
    }

    final mem = KayuhOfflineTileProvider._memCache[_cacheKey];
    if (mem != null) {
      final buffer = await ui.ImmutableBuffer.fromUint8List(mem);
      return await decode(buffer);
    }

    if (useSqlite) {
      try {
        final localBytes = await DatabaseHelper.instance.getMapTile(z, x, y);
        if (localBytes != null && localBytes.isNotEmpty) {
          KayuhOfflineTileProvider.putInMemory(_cacheKey, localBytes);
          final buffer = await ui.ImmutableBuffer.fromUint8List(localBytes);
          return await decode(buffer);
        }
      } catch (_) {}
    }

    final isSatellite = url.contains('satellite') || url.contains('World_Imagery');
    final urls = <String>[
      url,
      if (!isSatellite && !url.contains('openstreetmap.org'))
        'https://tile.openstreetmap.org/$z/$x/$y.png',
    ];
    for (final candidate in urls) {
      final isPrimary = candidate == url;
      try {
        final response = await http
            .get(Uri.parse(candidate), headers: {'User-Agent': 'com.kayuh.app/1.0'})
            .timeout(const Duration(seconds: 8));
        if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
          final bytes = response.bodyBytes;
          // Hanya simpan ke cache memori & SQLite jika berasal dari URL utama
          // (style Mapbox asli), agar tile fallback OSM tidak mengotori cache.
          if (isPrimary) {
            KayuhOfflineTileProvider.putInMemory(_cacheKey, bytes);
            if (useSqlite) {
              DatabaseHelper.instance
                  .saveMapTile(z: z, x: x, y: y, bytes: bytes, areaId: 'auto')
                  .ignore();
            }
          }
          final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
          return await decode(buffer);
        }
      } catch (_) {}
    }

    final fallback = await ui.ImmutableBuffer.fromUint8List(
      KayuhOfflineTileProvider._offlineFallbackPng,
    );
    return await decode(fallback);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _OfflineTileImageProvider && other._cacheKey == _cacheKey;

  @override
  int get hashCode => _cacheKey.hashCode;
}
