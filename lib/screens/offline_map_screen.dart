import 'dart:async';
import 'dart:convert';

import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_widgets.dart';

part 'offline_map_models.dart';
part 'offline_map_cards.dart';

class OfflineMapScreen extends StatefulWidget {
  const OfflineMapScreen({super.key});

  @override
  State<OfflineMapScreen> createState() => _OfflineMapScreenState();
}

class _OfflineMapScreenState extends State<OfflineMapScreen> {
  static const double _capacityMb = 2048;
  static const _catalog = _offlineCatalog;

  final TextEditingController _searchController = TextEditingController();
  List<_StoredArea> _storedAreas = [];
  List<_OfflineLocation> _onlineResults = [];
  _OfflineLocation? _selected;
  _DetailLevel _detailLevel = _DetailLevel.standar;
  String _query = '';
  bool _loading = true;
  bool _searchingOnline = false;
  Timer? _searchDebounce;

  final Map<String, double> _progress = {};
  final Map<String, Timer> _timers = {};

  @override
  void initState() {
    super.initState();
    _loadStoredAreas();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    for (final timer in _timers.values) {
      timer.cancel();
    }
    super.dispose();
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
        '&format=jsonv2&limit=10&addressdetails=1&countrycodes=id',
      );
      final response = await http.get(
        uri,
        headers: const {'User-Agent': 'kayuh-flutter-app/1.1'},
      ).timeout(const Duration(seconds: 8));
      if (!mounted || _query.trim() != query) return;
      if (response.statusCode == 200) {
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
    final results = _searchResults;
    final recommendations = _catalog
        .where((location) => location.recommended && !_isStored(location.id))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            KayuhLogo(size: 36),
            SizedBox(width: 10),
            Text('Peta Offline'),
          ],
        ),
      ),
      body: KayuhBackground(
        seed: 2,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  Text(
                    'Unduh sekali, pakai tanpa sinyal',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  KayuhCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Penyimpanan peta',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            Text(
                              '${formatNumber(_usedMb)} MB / 2 GB',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                          value: (_usedMb / _capacityMb).clamp(0, 1),
                          minHeight: 9,
                          borderRadius: BorderRadius.circular(99),
                          backgroundColor: scheme.outlineVariant,
                          valueColor: const AlwaysStoppedAnimation(
                            AppColors.forest,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Tile dirender sendiri dari data OpenStreetMap, label jalan dibuat besar supaya terbaca sekilas di stang maupun dasbor. Â© OpenStreetMap contributors.',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const SectionTitle(
                    title: 'Cari lokasi di peta',
                    subtitle:
                        'Ketik nama jalan, kelurahan, kecamatan, atau kota mana saja.',
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Cari Lubuk Buaya, Padang, Jakarta, dllâ€¦',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchingOnline
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Bersihkan pencarian',
                                  onPressed: () {
                                    _searchDebounce?.cancel();
                                    _searchController.clear();
                                    setState(() {
                                      _query = '';
                                      _onlineResults = [];
                                      _searchingOnline = false;
                                    });
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                    ),
                    onChanged: _onQueryChanged,
                    onSubmitted: (value) {
                      _searchDebounce?.cancel();
                      _searchOnline(value.trim());
                    },
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final location
                          in _catalog.where((item) => item.popular))
                        ActionChip(
                          avatar: const Icon(Icons.place_outlined, size: 17),
                          label: Text(location.name),
                          onPressed: () {
                            _searchController.text = location.name;
                            setState(() => _query = location.name);
                            _selectLocation(location);
                          },
                        ),
                    ],
                  ),
                  if (_query.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    if (results.isEmpty)
                      KayuhCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Lokasi tidak ditemukan',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Coba nama kota/kabupaten terdekat, misalnya Padang, Pariaman, Bukittinggi, Solok, atau Mentawai.',
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      Text(
                        '${results.length} lokasi ditemukan',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 8),
                      ...results.map(_locationResultCard),
                    ],
                  ],
                  if (_selected != null) ...[
                    const SizedBox(height: 16),
                    _selectedLocationCard(_selected!),
                  ],
                  const SizedBox(height: 22),
                  const SectionTitle(title: 'Area tersimpan'),
                  const SizedBox(height: 10),
                  if (_storedAreas.isEmpty)
                    const KayuhCard(
                      child: Text(
                        'Belum ada area tersimpan. Cari lokasi di atas lalu unduh areanya.',
                      ),
                    ),
                  ..._storedAreas.map(_storedAreaCard),
                  const SizedBox(height: 22),
                  const SectionTitle(
                    title: 'Rekomendasi area',
                    subtitle: 'Area yang sering dilewati dari Padang.',
                  ),
                  const SizedBox(height: 10),
                  if (recommendations.isEmpty)
                    const KayuhCard(
                      child: Text('Semua rekomendasi sudah tersimpan.'),
                    ),
                  ...recommendations.map(_locationResultCard),
                  const SizedBox(height: 16),
                  KayuhCard(
                    child: Text(
                      'Catatan jujur: unduhan di layar ini masih simulasi UI. '
                      'Tile sungguhan belum diunduh. Tile offline harus dirender '
                      'sendiri dari data OpenStreetMap atau memakai penyedia yang '
                      'secara eksplisit mengizinkan penggunaan offline. Jangan '
                      'mengunduh tile secara massal dari tile.openstreetmap.org. '
                      'Atribusi Â© OpenStreetMap contributors tetap ditampilkan.',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

}
