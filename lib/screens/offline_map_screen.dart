import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity_mode.dart';
import '../services/auth_service.dart';
import '../services/compass_service.dart';
import '../services/mapbox_config.dart';
import '../services/database_helper.dart';
import '../services/offline_tile_provider.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_widgets.dart';

part 'offline_map_models.dart';
part 'offline_map_cards.dart';
part 'offline_map_explore.dart';
part 'offline_map_storage.dart';

class OfflineMapScreen extends StatefulWidget {
  final AppSettings? settings;
  const OfflineMapScreen({super.key, this.settings});

  @override
  State<OfflineMapScreen> createState() => _OfflineMapScreenState();
}

class _OfflineMapScreenState extends State<OfflineMapScreen>
    with SingleTickerProviderStateMixin {
  static const double _capacityMb = 2048;
  static const _catalog = _offlineCatalog;

  final TextEditingController _searchController = TextEditingController();
  final MapController _mapController = MapController();
  static const LatLng _padang = LatLng(-0.9492, 100.3543);

  List<_StoredArea> _storedAreas = [];
  List<_OfflineLocation> _onlineResults = [];
  _OfflineLocation? _selected;
  _DetailLevel _detailLevel = _DetailLevel.standar;
  String _query = '';
  bool _loading = true;
  bool _searchingOnline = false;
  int _searchSeq = 0;
  bool _isOnline = true;
  bool _satelliteMode = false;
  bool _is3dMap = false;
  bool _routing = false;
  bool _followPosition = true;
  bool _compassFollow = true;
  double _mapRotation = 0;
  double _smoothRotation = 0;
  double _pulsePhase = 0;
  double? _compassHeading;
  double? _gpsHeading;
  double _gpsSpeedKmh = 0;
  String _activeFilter = 'Rute';
  ActivityMode _routeMode = ActivityMode.sepeda;
  LatLng? _currentPos;
  List<LatLng> _routePoints = [];
  double? _routeDistanceMeters;
  int? _routeDurationSeconds;
  Timer? _searchDebounce;
  Ticker? _ticker;
  Duration _lastTick = Duration.zero;
  StreamSubscription<double>? _compassSub;
  StreamSubscription<Position>? _posSub;

  double get _activeHeading {
    if (_gpsSpeedKmh >= 2.5 && _gpsHeading != null && _gpsHeading! >= 0) {
      return _gpsHeading!;
    }
    if (_compassHeading != null) return _compassHeading!;
    if (_gpsHeading != null && _gpsHeading! >= 0) return _gpsHeading!;
    return 0.0;
  }

  final Map<String, double> _progress = {};
  final Map<String, Timer> _timers = {};

  @override
  void initState() {
    super.initState();
    _loadStoredAreas();
    _checkConnectivity();
    _initLiveLocationAndCompass();
  }

  @override
  void didUpdateWidget(OfflineMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings?.userId != widget.settings?.userId) {
      _loadStoredAreas();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _compassSub?.cancel();
    _posSub?.cancel();
    _ticker?.dispose();
    _searchController.dispose();
    _mapController.dispose();
    for (final timer in _timers.values) {
      timer.cancel();
    }
    super.dispose();
  }

  Future<void> _checkConnectivity() async {
    try {
      final res = await InternetAddress.lookup('tile.openstreetmap.org')
          .timeout(const Duration(seconds: 4));
      if (!mounted) return;
      setState(() => _isOnline = res.isNotEmpty);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isOnline = false);
    }
  }

  void _centerOnCurrentPos() {
    final target = _currentPos ?? _padang;
    setState(() {
      _followPosition = true;
      _compassFollow = true;
      _smoothRotation = -_activeHeading;
      _mapRotation = _smoothRotation;
    });
    try {
      _mapController.moveAndRotate(target, 16.0, _smoothRotation);
    } catch (_) {}
  }

  void _toggleCompassFollow() {
    setState(() {
      _compassFollow = !_compassFollow;
      if (_compassFollow) {
        _followPosition = true;
        _smoothRotation = -_activeHeading;
        _mapRotation = _smoothRotation;
      } else {
        _smoothRotation = 0;
        _mapRotation = 0;
      }
    });
    try {
      if (_compassFollow) {
        _mapController.moveAndRotate(
          _currentPos ?? _padang,
          _mapController.camera.zoom,
          _smoothRotation,
        );
      } else {
        _mapController.rotate(0);
      }
    } catch (_) {}
  }

  void _changeRouteMode(ActivityMode mode) {
    setState(() => _routeMode = mode);
    if (_selected != null) {
      _fetchFastestRoute(_selected!);
    }
  }

  void _pickDestination(_OfflineLocation location) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selected = location;
      _detailLevel = _DetailLevel.standar;
      _query = '';
      _searchController.clear();
      _onlineResults = [];
    });
    try {
      _mapController.move(LatLng(location.lat, location.lng), 14.0);
    } catch (_) {}
    _fetchFastestRoute(location);
  }

  Future<void> _fetchFastestRoute(_OfflineLocation dest) async {
    final origin = _currentPos ?? _padang;
    final mapboxProfile = switch (_routeMode) {
      ActivityMode.sepeda => 'cycling',
      ActivityMode.lari || ActivityMode.jalan => 'walking',
      ActivityMode.motor || ActivityMode.mobil => 'driving',
    };
    final osrmProfile = switch (_routeMode) {
      ActivityMode.sepeda => 'cycling',
      ActivityMode.lari || ActivityMode.jalan => 'foot',
      ActivityMode.motor || ActivityMode.mobil => 'driving',
    };
    setState(() => _routing = true);
    try {
      final urls = [
        MapboxConfig.directionsUrl(
          profile: mapboxProfile,
          startLng: origin.longitude, startLat: origin.latitude,
          endLng: dest.lng, endLat: dest.lat,
        ),
        'https://router.project-osrm.org/route/v1/$osrmProfile/${origin.longitude},${origin.latitude};${dest.lng},${dest.lat}?overview=full&geometries=geojson',
      ];
      for (final url in urls) {
        final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 8));
        if (!mounted) return;
        if (res.statusCode == 200) {
          final json = jsonDecode(res.body) as Map<String, dynamic>;
          final routes = json['routes'] as List?;
          if (routes != null && routes.isNotEmpty) {
            final first = Map<String, dynamic>.from(routes.first as Map);
            final coords = (first['geometry']['coordinates'] as List)
                .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
                .toList();
            setState(() {
              _isOnline = true;
              _routePoints = coords;
              _routeDistanceMeters = (first['distance'] as num?)?.toDouble();
              _routeDurationSeconds = (first['duration'] as num?)?.round();
            });
            if (coords.length >= 2) {
              try {
                _mapController.fitCamera(
                  CameraFit.bounds(
                    bounds: LatLngBounds.fromPoints(coords),
                    padding: const EdgeInsets.fromLTRB(44, 140, 44, 240),
                  ),
                );
              } catch (_) {}
            }
            return;
          }
        }
      }
    } catch (_) {
      if (mounted) _checkConnectivity();
    } finally {
      if (mounted) setState(() => _routing = false);
    }
  }

  void _onQueryChanged(String value) {
    _searchDebounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      _searchSeq++;
      setState(() {
        _query = value;
        _onlineResults = [];
        _searchingOnline = false;
      });
      return;
    }
    _searchSeq++;
    setState(() {
      _query = value;
      _onlineResults = [];
      _searchingOnline = true;
    });
    _searchDebounce = Timer(const Duration(milliseconds: 240), () {
      _searchOnline(trimmed);
    });
  }

  Future<void> _searchOnline(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final seq = ++_searchSeq;
    setState(() => _searchingOnline = true);
    if (_currentPos == null) {
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null && mounted && seq == _searchSeq) {
          _currentPos = LatLng(last.latitude, last.longitude);
        }
      } catch (_) {}
    }
    if (!mounted || seq != _searchSeq) return;
    final origin = _currentPos ?? _padang;
    final all = <_OfflineLocation>[];
    final seen = <String>{};

    void merge(List<_OfflineLocation> list) {
      if (!mounted || seq != _searchSeq || list.isEmpty) return;
      for (final item in list) {
        final key =
            '${item.name.toLowerCase()}_${item.lat.toStringAsFixed(3)}_${item.lng.toStringAsFixed(3)}';
        if (seen.add(key)) all.add(item);
      }
      final q = trimmed.toLowerCase();
      int relevance(_OfflineLocation loc) {
        final n = loc.name.toLowerCase();
        if (n == q) return 0;
        if (n.startsWith(q)) return 1;
        if (n.contains(q)) return 2;
        if (loc.region.toLowerCase().contains(q)) return 3;
        return 4;
      }

      double distOf(_OfflineLocation loc) => Geolocator.distanceBetween(
            origin.latitude,
            origin.longitude,
            loc.lat,
            loc.lng,
          );
      final sorted = List<_OfflineLocation>.of(all)
        ..sort((a, b) {
          final rel = relevance(a).compareTo(relevance(b));
          if (rel != 0) return rel;
          return distOf(a).compareTo(distOf(b));
        });
      setState(() {
        if (sorted.isNotEmpty) _isOnline = true;
        _onlineResults = sorted.take(15).toList();
      });
    }

    try {
      await Future.wait([
        _searchMapbox(trimmed, origin).then(merge),
        _searchPhoton(trimmed, origin).then(merge),
        _searchNominatim(trimmed, origin, bounded: false).then(merge),
      ]);
    } catch (_) {
      // Tetap gunakan hasil katalog lokal bila sedang offline.
    } finally {
      if (mounted && seq == _searchSeq) {
        setState(() => _searchingOnline = false);
      }
    }
  }

  Future<List<_OfflineLocation>> _searchPhoton(
    String query,
    LatLng origin,
  ) async {
    try {
      final uri = Uri.parse(
        'https://photon.komoot.io/api/'
        '?q=${Uri.encodeQueryComponent(query)}'
        '&lat=${origin.latitude}&lon=${origin.longitude}&limit=10',
      );
      final response = await http
          .get(uri, headers: const {'User-Agent': 'kayuh-flutter-app/1.1'})
          .timeout(const Duration(seconds: 7));
      if (response.statusCode != 200) return const [];
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final features = decoded['features'] as List? ?? const [];
      final out = <_OfflineLocation>[];
      for (final raw in features) {
        final f = Map<String, dynamic>.from(raw as Map);
        final coords = f['geometry']?['coordinates'] as List?;
        final props = Map<String, dynamic>.from((f['properties'] as Map?) ?? {});
        if (coords == null || coords.length < 2) continue;
        final lng = (coords[0] as num).toDouble();
        final lat = (coords[1] as num).toDouble();
        final name = (props['name'] as String?)?.trim() ??
            (props['street'] as String?)?.trim() ??
            query;
        final sub = [
          props['street'],
          props['district'] ?? props['locality'],
          props['city'] ?? props['county'],
          props['state'],
        ]
            .whereType<String>()
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty && e.toLowerCase() != name.toLowerCase())
            .toSet()
            .take(3)
            .join(', ');
        out.add(
          _OfflineLocation(
            id: 'ph_${props['osm_id'] ?? '${lat}_$lng'}',
            name: name,
            region: sub.isEmpty ? 'OpenStreetMap' : sub,
            lat: lat,
            lng: lng,
            baseSizeMb: 28,
          ),
        );
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<List<_OfflineLocation>> _searchNominatim(
    String query,
    LatLng origin, {
    required bool bounded,
  }) async {
    try {
      final delta = bounded ? 0.50 : 2.0;
      final minLon = origin.longitude - delta;
      final maxLon = origin.longitude + delta;
      final minLat = origin.latitude - delta;
      final maxLat = origin.latitude + delta;
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search'
        '?q=${Uri.encodeQueryComponent(query)}'
        '&format=jsonv2&limit=10&addressdetails=1&accept-language=id'
        '&viewbox=$minLon,$maxLat,$maxLon,$minLat&bounded=${bounded ? 1 : 0}',
      );
      final response = await http
          .get(uri, headers: const {'User-Agent': 'kayuh-flutter-app/1.1'})
          .timeout(const Duration(seconds: 7));
      if (response.statusCode != 200) return const [];
      final decoded = jsonDecode(response.body) as List;
      final mapped = <_OfflineLocation>[];
      for (final raw in decoded) {
        final item = Map<String, dynamic>.from(raw as Map);
        final lat = double.tryParse('${item['lat']}');
        final lng = double.tryParse('${item['lon']}');
        if (lat == null || lng == null) continue;
        final displayName = (item['display_name'] as String?) ?? query;
        final parts = displayName.split(',').map((e) => e.trim()).toList();
        final title = (item['name'] as String?)?.trim().isNotEmpty == true
            ? (item['name'] as String).trim()
            : parts.first;
        final region = parts.length > 1
            ? parts.skip(1).take(3).join(', ')
            : 'Indonesia';
        mapped.add(
          _OfflineLocation(
            id: 'osm_${item['place_id'] ?? '${lat}_$lng'}',
            name: title,
            region: region,
            lat: lat,
            lng: lng,
            baseSizeMb: 28,
          ),
        );
      }
      return mapped;
    } catch (_) {
      return const [];
    }
  }

  double get _usedMb =>
      _storedAreas.fold<double>(0, (sum, area) => sum + area.sizeMb);

  bool _isStored(String id) => _storedAreas.any((area) => area.id == id);

  List<_OfflineLocation> get _searchResults {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return const [];
    final local = _catalog.where(
      (location) =>
          location.name.toLowerCase().contains(query) ||
          location.region.toLowerCase().contains(query),
    );
    final merged = <_OfflineLocation>[];
    final seenKeys = <String>{};

    void addIfNew(_OfflineLocation loc) {
      final key =
          '${loc.name.toLowerCase()}_${loc.lat.toStringAsFixed(2)}_${loc.lng.toStringAsFixed(2)}';
      if (seenKeys.add(key)) merged.add(loc);
    }

    for (final item in local) {
      addIfNew(item);
    }
    for (final item in _onlineResults) {
      addIfNew(item);
    }

    int relevance(_OfflineLocation loc) {
      final n = loc.name.toLowerCase();
      if (n == query) return 0;
      if (n.startsWith(query)) return 1;
      if (n.contains(query)) return 2;
      if (loc.region.toLowerCase().contains(query)) return 3;
      return 4;
    }

    merged.sort((a, b) => relevance(a).compareTo(relevance(b)));
    return merged;
  }

  void _selectLocation(_OfflineLocation location) {
    setState(() {
      _selected = location;
      _detailLevel = _DetailLevel.standar;
    });
  }

  void _updateState(VoidCallback fn) => setState(fn);


  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          _buildExploreMap(),
          _buildRightControls(),
          _buildTopSearchBar(),
          if (_selected != null) _buildFloatingRouteCard(_selected!),
          _buildBottomSheet(scheme),
        ],
      ),
    );
  }
}
