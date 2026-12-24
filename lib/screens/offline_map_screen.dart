import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity_mode.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_widgets.dart';

part 'offline_map_models.dart';
part 'offline_map_cards.dart';
part 'offline_map_explore.dart';

class OfflineMapScreen extends StatefulWidget {
  const OfflineMapScreen({super.key});

  @override
  State<OfflineMapScreen> createState() => _OfflineMapScreenState();
}

class _OfflineMapScreenState extends State<OfflineMapScreen> {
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
  bool _isOnline = true;
  bool _satelliteMode = false;
  bool _is3dMap = false;
  bool _routing = false;
  double _mapRotation = 0;
  String _activeFilter = 'Rute';
  ActivityMode _routeMode = ActivityMode.sepeda;
  LatLng? _currentPos;
  List<LatLng> _routePoints = [];
  double? _routeDistanceMeters;
  int? _routeDurationSeconds;
  Timer? _searchDebounce;

  final Map<String, double> _progress = {};
  final Map<String, Timer> _timers = {};

  @override
  void initState() {
    super.initState();
    _loadStoredAreas();
    _checkConnectivity();
    _loadCurrentPos();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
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

  Future<void> _loadCurrentPos() async {
    try {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }
      final pos = await Geolocator.getLastKnownPosition() ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 6),
            ),
          );
      if (!mounted) return;
      setState(() => _currentPos = LatLng(pos.latitude, pos.longitude));
      if (_selected == null) {
        try {
          _mapController.move(_currentPos!, 14.5);
        } catch (_) {}
      }
    } catch (_) {}
  }

  void _centerOnCurrentPos() {
    final target = _currentPos ?? _padang;
    try {
      _mapController.moveAndRotate(target, 15.5, 0);
    } catch (_) {}
    _loadCurrentPos();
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
    final profile = switch (_routeMode) {
      ActivityMode.sepeda => 'cycling',
      ActivityMode.lari || ActivityMode.jalan => 'foot',
      ActivityMode.motor || ActivityMode.mobil => 'driving',
    };
    setState(() => _routing = true);
    try {
      final url =
          'https://router.project-osrm.org/route/v1/$profile/'
          '${origin.longitude},${origin.latitude};${dest.lng},${dest.lat}'
          '?overview=full&geometries=geojson';
      final res = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 8));
      if (!mounted) return;
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final routes = json['routes'] as List?;
        if (routes != null && routes.isNotEmpty) {
          final first = Map<String, dynamic>.from(routes.first as Map);
          final coords = (first['geometry']['coordinates'] as List)
              .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
              .toList();
          final dist = (first['distance'] as num?)?.toDouble();
          final dur = (first['duration'] as num?)?.round();
          setState(() {
            _isOnline = true;
            _routePoints = coords;
            _routeDistanceMeters = dist;
            _routeDurationSeconds = dur;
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
    } catch (_) {
      if (mounted) _checkConnectivity();
    } finally {
      if (mounted) setState(() => _routing = false);
    }
  }

  void _onQueryChanged(String value) {
    setState(() => _query = value);
    _searchDebounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      setState(() {
        _onlineResults = [];
        _searchingOnline = false;
      });
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 450), () {
      _searchOnline(trimmed);
    });
  }

  Future<void> _searchOnline(String query) async {
    if (query.isEmpty) return;
    setState(() => _searchingOnline = true);
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search'
        '?q=${Uri.encodeQueryComponent(query)}'
        '&format=jsonv2&limit=10&addressdetails=1',
      );
      final response = await http.get(
        uri,
        headers: const {'User-Agent': 'kayuh-flutter-app/1.1'},
      ).timeout(const Duration(seconds: 8));
      if (!mounted || _query.trim() != query) return;
      if (response.statusCode == 200) {
        if (!_isOnline) setState(() => _isOnline = true);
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
        setState(() => _onlineResults = mapped);
      }
    } catch (_) {
      // Tetap gunakan hasil katalog lokal bila sedang offline.
    } finally {
      if (mounted) setState(() => _searchingOnline = false);
    }
  }

  Future<void> _loadStoredAreas() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('offlineStoredAreasV2');
    List<_StoredArea> areas;
    if (raw == null) {
      areas = [];
    } else {
      final decoded = jsonDecode(raw) as List;
      areas = decoded
          .map((e) => _StoredArea.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    if (!mounted) return;
    setState(() {
      _storedAreas = areas;
      _loading = false;
    });
  }

  Future<void> _saveStoredAreas([List<_StoredArea>? areas]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'offlineStoredAreasV2',
      jsonEncode((areas ?? _storedAreas).map((a) => a.toMap()).toList()),
    );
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
    final merged = <_OfflineLocation>[..._onlineResults];
    final seenNames = merged.map((e) => e.name.toLowerCase()).toSet();
    for (final item in local) {
      if (seenNames.add(item.name.toLowerCase())) {
        merged.add(item);
      }
    }
    return merged;
  }

  void _selectLocation(_OfflineLocation location) {
    setState(() {
      _selected = location;
      _detailLevel = _DetailLevel.standar;
    });
  }

  /// Simulasi unduhan.
  ///
  /// UI, progres, dan status tersimpan nyata di aplikasi; tile peta
  /// sungguhan belum diunduh. Tile offline nantinya harus dirender
  /// sendiri dari data OpenStreetMap atau berasal dari penyedia yang
  /// mengizinkan offline. Jangan bulk-download tile.openstreetmap.org.
  void _startDownload(_OfflineLocation location) {
    _timers[location.id]?.cancel();
    setState(() => _progress[location.id] = 0);
    _timers[location.id] = Timer.periodic(
      const Duration(milliseconds: 120),
      (timer) async {
        if (!mounted) {
          timer.cancel();
          return;
        }
        final next = (_progress[location.id] ?? 0) + 0.045;
        if (next < 1) {
          setState(() => _progress[location.id] = next);
          return;
        }
        timer.cancel();
        final area = _StoredArea(
          id: location.id,
          name: location.name,
          detail:
              '25Ã—25 km Â· ${_detailLevel.zoomLabel} Â· diperbarui ${formatDate(DateTime.now())}',
          sizeMb: location.sizeFor(_detailLevel),
          downloadedAt: DateTime.now(),
        );
        setState(() {
          _progress.remove(location.id);
          _storedAreas = [
            area,
            ..._storedAreas.where((stored) => stored.id != location.id),
          ];
        });
        await _saveStoredAreas();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Area ${location.name} masuk Area tersimpan (simulasi unduhan).',
            ),
          ),
        );
      },
    );
  }

  Future<void> _deleteArea(_StoredArea area) async {
    _timers[area.id]?.cancel();
    setState(() {
      _storedAreas =
          _storedAreas.where((stored) => stored.id != area.id).toList();
      _progress.remove(area.id);
    });
    await _saveStoredAreas();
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
