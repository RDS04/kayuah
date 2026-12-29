/// Konfigurasi terpusat Mapbox API untuk seluruh peta, pencarian lokasi, dan rute di KAYUAH.
class MapboxConfig {
  MapboxConfig._();

  static const String accessToken = String.fromEnvironment(
    'MAPBOX_ACCESS_TOKEN',
    defaultValue: '',
  );

  static const String customStyleId = 'pirex/c1sp8h07dsq1g5zhpqyezyo28';

  static const String streetsTileUrl =
      'https://api.mapbox.com/styles/v1/$customStyleId/tiles/256/{z}/{x}/{y}@2x?access_token=$accessToken';

  static const String satelliteTileUrl =
      'https://api.mapbox.com/styles/v1/mapbox/satellite-streets-v12/tiles/256/{z}/{x}/{y}@2x?access_token=$accessToken';

  static const String outdoorsTileUrl =
      'https://api.mapbox.com/styles/v1/mapbox/outdoors-v12/tiles/256/{z}/{x}/{y}@2x?access_token=$accessToken';

  static const String darkTileUrl =
      'https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/256/{z}/{x}/{y}@2x?access_token=$accessToken';

  static String tileDownloadUrl(int z, int x, int y) =>
      'https://api.mapbox.com/styles/v1/$customStyleId/tiles/256/$z/$x/$y@2x?access_token=$accessToken';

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
