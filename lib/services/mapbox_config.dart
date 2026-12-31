/// Konfigurasi terpusat Mapbox API untuk seluruh peta, pencarian lokasi, dan rute di KAYUAH.
class MapboxConfig {
  MapboxConfig._();

  static const String accessToken = String.fromEnvironment(
    'MAPBOX_ACCESS_TOKEN',
    defaultValue: '',
  );

  static bool get hasToken => accessToken.trim().isNotEmpty;

  static const String customStyleId = 'pirex/ch11kigcl4fe2odgzhosoynst';

  static String get streetsTileUrl => hasToken
      ? 'https://api.mapbox.com/styles/v1/$customStyleId/tiles/256/{z}/{x}/{y}@2x?access_token=$accessToken'
      : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  static String get satelliteTileUrl => hasToken
      ? 'https://api.mapbox.com/styles/v1/mapbox/satellite-streets-v12/tiles/256/{z}/{x}/{y}@2x?access_token=$accessToken'
      : 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';

  static String get outdoorsTileUrl => hasToken
      ? 'https://api.mapbox.com/styles/v1/mapbox/outdoors-v12/tiles/256/{z}/{x}/{y}@2x?access_token=$accessToken'
      : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  static String get darkTileUrl => hasToken
      ? 'https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/256/{z}/{x}/{y}@2x?access_token=$accessToken'
      : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  static String tileDownloadUrl(int z, int x, int y) => hasToken
      ? 'https://api.mapbox.com/styles/v1/$customStyleId/tiles/256/$z/$x/$y@2x?access_token=$accessToken'
      : 'https://tile.openstreetmap.org/$z/$x/$y.png';

  static String geocodingUrl(String query, double lat, double lng) =>
      'https://api.mapbox.com/geocoding/v5/mapbox.places/${Uri.encodeComponent(query)}.json'
      '?access_token=$accessToken&proximity=$lng,$lat&language=id&limit=10';

  static String directionsUrl({
    required String profile,
    required double startLng,
    required double startLat,
    required double endLng,
    required double endLat,
  }) =>
      'https://api.mapbox.com/directions/v5/mapbox/$profile/'
      '$startLng,$startLat;$endLng,$endLat'
      '?geometries=geojson&overview=full&access_token=$accessToken';
}
