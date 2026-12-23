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

enum _DetailLevel {
  hemat('Hemat', 'Zoom 13–15', 0.55),
  standar('Standar', 'Zoom 14–16', 1),
  detail('Detail', 'Zoom 14–17', 1.9);

  final String label;
  final String zoomLabel;
  final double sizeMultiplier;
  const _DetailLevel(this.label, this.zoomLabel, this.sizeMultiplier);
}

class _OfflineLocation {
  final String id;
  final String name;
  final String region;
  final double lat;
  final double lng;
  final double baseSizeMb;
  final bool popular;
  final bool recommended;

  const _OfflineLocation({
    required this.id,
    required this.name,
    required this.region,
    required this.lat,
    required this.lng,
    required this.baseSizeMb,
    this.popular = false,
    this.recommended = false,
  });

  double sizeFor(_DetailLevel level) => baseSizeMb * level.sizeMultiplier;
}

class _StoredArea {
  final String id;
  final String name;
  final String detail;
  final double sizeMb;
  final DateTime downloadedAt;
  final bool isSample;

  const _StoredArea({
    required this.id,
    required this.name,
    required this.detail,
    required this.sizeMb,
    required this.downloadedAt,
    this.isSample = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'detail': detail,
        'sizeMb': sizeMb,
        'downloadedAt': downloadedAt.toIso8601String(),
        'isSample': isSample,
      };

  factory _StoredArea.fromMap(Map<String, dynamic> map) => _StoredArea(
        id: map['id'] as String,
        name: map['name'] as String,
        detail: map['detail'] as String,
        sizeMb: (map['sizeMb'] as num).toDouble(),
        downloadedAt: DateTime.parse(map['downloadedAt'] as String),
        isSample: map['isSample'] as bool? ?? false,
      );
}

class OfflineMapScreen extends StatefulWidget {
  const OfflineMapScreen({super.key});

  @override
  State<OfflineMapScreen> createState() => _OfflineMapScreenState();
}

class _OfflineMapScreenState extends State<OfflineMapScreen> {
  static const double _capacityMb = 2048;
  static const _catalog = [
    _OfflineLocation(
      id: 'padang',
      name: 'Padang & sekitarnya',
      region: 'Kota Padang · area gowes utama',
      lat: -0.9492,
      lng: 100.3543,
      baseSizeMb: 72,
      popular: true,
      recommended: true,
    ),
    _OfflineLocation(
      id: 'lubuk-buaya',
      name: 'Lubuk Buaya',
      region: 'Kec. Koto Tangah · Kota Padang',
      lat: -0.8225,
      lng: 100.3264,
      baseSizeMb: 24,
      popular: true,
    ),
    _OfflineLocation(
      id: 'koto-tangah',
      name: 'Koto Tangah',
      region: 'Kota Padang bagian utara · jalur BIM',
      lat: -0.8419,
      lng: 100.3358,
      baseSizeMb: 28,
    ),
    _OfflineLocation(
      id: 'tabing',
      name: 'Tabing',
      region: 'Kec. Koto Tangah · Kota Padang',
      lat: -0.8758,
      lng: 100.3472,
      baseSizeMb: 20,
    ),
    _OfflineLocation(
      id: 'air-tawar',
      name: 'Air Tawar',
      region: 'Kec. Padang Utara · Pantai & UNP',
      lat: -0.8975,
      lng: 100.3508,
      baseSizeMb: 19,
    ),
    _OfflineLocation(
      id: 'ulak-karang',
      name: 'Ulak Karang',
      region: 'Kec. Padang Utara · Kota Padang',
      lat: -0.9142,
      lng: 100.3497,
      baseSizeMb: 18,
    ),
    _OfflineLocation(
      id: 'siteba',
      name: 'Siteba & Nanggalo',
      region: 'Kec. Nanggalo · Kota Padang',
      lat: -0.8961,
      lng: 100.3717,
      baseSizeMb: 22,
    ),
    _OfflineLocation(
      id: 'kuranji',
      name: 'Kuranji & By Pass',
      region: 'Kec. Kuranji · Kota Padang',
      lat: -0.9036,
      lng: 100.4022,
      baseSizeMb: 26,
    ),
    _OfflineLocation(
      id: 'pauh',
      name: 'Pauh & Limau Manis',
      region: 'Kec. Pauh · jalur Kampus Unand',
      lat: -0.9169,
      lng: 100.4450,
      baseSizeMb: 27,
    ),
    _OfflineLocation(
      id: 'padang-barat',
      name: 'Padang Barat & Pantai Padang',
      region: 'Kec. Padang Barat · pusat kota',
      lat: -0.9378,
      lng: 100.3536,
      baseSizeMb: 21,
      popular: true,
    ),
    _OfflineLocation(
      id: 'padang-timur',
      name: 'Padang Timur & Andalas',
      region: 'Kec. Padang Timur · Kota Padang',
      lat: -0.9417,
      lng: 100.3789,
      baseSizeMb: 20,
    ),
    _OfflineLocation(
      id: 'padang-selatan',
      name: 'Padang Selatan & Teluk Bayur',
      region: 'Kec. Padang Selatan · Kota Padang',
      lat: -0.9781,
      lng: 100.3711,
      baseSizeMb: 23,
    ),
    _OfflineLocation(
      id: 'lubuk-begalung',
      name: 'Lubuk Begalung',
      region: 'Kec. Lubuk Begalung · Kota Padang',
      lat: -0.9614,
      lng: 100.4014,
      baseSizeMb: 24,
    ),
    _OfflineLocation(
      id: 'lubuk-kilangan',
      name: 'Lubuk Kilangan & Indarung',
      region: 'Kec. Lubuk Kilangan · jalur Sitinjau Lauik',
      lat: -0.9522,
      lng: 100.4644,
      baseSizeMb: 26,
    ),
    _OfflineLocation(
      id: 'bungus',
      name: 'Bungus Teluk Kabung',
      region: 'Kec. Bungus · pesisir selatan Padang',
      lat: -1.0339,
      lng: 100.4072,
      baseSizeMb: 29,
    ),
    _OfflineLocation(
      id: 'bukittinggi',
      name: 'Bukittinggi',
      region: 'Kota Bukittinggi · Ngarai Sianok',
      lat: -0.3050,
      lng: 100.3690,
      baseSizeMb: 54,
      popular: true,
      recommended: true,
    ),
    _OfflineLocation(
      id: 'padang-panjang',
      name: 'Padang Panjang',
      region: 'Kota Padang Panjang · jalur Bukittinggi',
      lat: -0.4620,
      lng: 100.4050,
      baseSizeMb: 38,
      recommended: true,
    ),
    _OfflineLocation(
      id: 'pariaman',
      name: 'Pariaman',
      region: 'Kota Pariaman · pesisir barat',
      lat: -0.6260,
      lng: 100.1200,
      baseSizeMb: 46,
      popular: true,
    ),
    _OfflineLocation(
      id: 'solok',
      name: 'Solok',
      region: 'Kota Solok · jalur Danau Singkarak',
      lat: -0.7900,
      lng: 100.6500,
      baseSizeMb: 49,
      recommended: true,
    ),
    _OfflineLocation(
      id: 'danau-singkarak',
      name: 'Danau Singkarak',
      region: 'Kab. Solok & Tanah Datar',
      lat: -0.6120,
      lng: 100.5450,
      baseSizeMb: 58,
      popular: true,
    ),
    _OfflineLocation(
      id: 'danau-maninjau',
      name: 'Danau Maninjau',
      region: 'Kab. Agam · Kelok 44',
      lat: -0.3100,
      lng: 100.2300,
      baseSizeMb: 52,
      popular: true,
    ),
    _OfflineLocation(
      id: 'sawahlunto',
      name: 'Sawahlunto',
      region: 'Kota Sawahlunto · kota tambang lama',
      lat: -0.6800,
      lng: 100.7800,
      baseSizeMb: 36,
    ),
    _OfflineLocation(
      id: 'payakumbuh',
      name: 'Payakumbuh',
      region: 'Kota Payakumbuh · Lembah Harau',
      lat: -0.2200,
      lng: 100.6300,
      baseSizeMb: 44,
    ),
    _OfflineLocation(
      id: 'batusangkar',
      name: 'Batusangkar',
      region: 'Kab. Tanah Datar · Istano Basa',
      lat: -0.4600,
      lng: 100.5900,
      baseSizeMb: 41,
    ),
    _OfflineLocation(
      id: 'pesisir-selatan',
      name: 'Pesisir Selatan',
      region: 'Painan · pesisir selatan',
      lat: -1.3500,
      lng: 100.5700,
      baseSizeMb: 64,
      recommended: true,
    ),
    _OfflineLocation(
      id: 'lubuk-basung',
      name: 'Lubuk Basung',
      region: 'Kab. Agam · jalur Maninjau',
      lat: -0.3200,
      lng: 100.0500,
      baseSizeMb: 39,
    ),
    _OfflineLocation(
      id: 'dharmasraya',
      name: 'Dharmasraya',
      region: 'Pulau Punjung · jalur lintas Sumatera',
      lat: -1.0000,
      lng: 101.4800,
      baseSizeMb: 57,
    ),
    _OfflineLocation(
      id: 'pasaman-barat',
      name: 'Pasaman Barat',
      region: 'Simpang Empat · pesisir utara',
      lat: 0.0700,
      lng: 99.8200,
      baseSizeMb: 61,
    ),
    _OfflineLocation(
      id: 'mentawai',
      name: 'Mentawai',
      region: 'Tua Pejat · Kepulauan Mentawai',
      lat: -2.0400,
      lng: 99.5900,
      baseSizeMb: 68,
    ),
  ];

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
              '25×25 km · ${_detailLevel.zoomLabel} · diperbarui ${formatDate(DateTime.now())}',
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
                          'Tile dirender sendiri dari data OpenStreetMap, label jalan dibuat besar supaya terbaca sekilas di stang maupun dasbor. © OpenStreetMap contributors.',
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
                      hintText: 'Cari Lubuk Buaya, Padang, Jakarta, dll…',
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
                      'Atribusi © OpenStreetMap contributors tetap ditampilkan.',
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

  Widget _locationResultCard(_OfflineLocation location) {
    final stored = _isStored(location.id);
    final progress = _progress[location.id];
    return KayuhCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: stored
              ? AppColors.forest.withValues(alpha: 0.14)
              : AppColors.signOrange.withValues(alpha: 0.13),
          child: Icon(
            stored ? Icons.offline_pin_outlined : Icons.map_outlined,
            color: stored ? AppColors.forest : AppColors.signOrange,
          ),
        ),
        title: Text(
          location.name,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        subtitle: Text(
          '${location.region}\n±${formatNumber(location.baseSizeMb)} MB · Standar',
        ),
        isThreeLine: true,
        trailing: progress != null
            ? SizedBox(
                width: 42,
                height: 42,
                child: CircularProgressIndicator(value: progress),
              )
            : Chip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(
                  stored ? Icons.check : Icons.download_outlined,
                  size: 16,
                ),
                label: Text(stored ? 'Tersimpan' : 'Unduh'),
              ),
        onTap: () => _selectLocation(location),
      ),
    );
  }

  Widget _selectedLocationCard(_OfflineLocation location) {
    final stored = _isStored(location.id);
    final progress = _progress[location.id];
    final center = LatLng(location.lat, location.lng);
    const delta = 0.11;
    final bounds = [
      LatLng(location.lat - delta, location.lng - delta),
      LatLng(location.lat - delta, location.lng + delta),
      LatLng(location.lat + delta, location.lng + delta),
      LatLng(location.lat + delta, location.lng - delta),
    ];

    return KayuhCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: SizedBox(
              height: 220,
              child: FlutterMap(
                key: ValueKey('${location.id}_${location.lat}_${location.lng}'),
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: 11,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.kayuh.kayuh',
                  ),
                  PolygonLayer(
                    polygons: [
                      Polygon(
                        points: bounds,
                        color: AppColors.signOrange.withValues(alpha: 0.16),
                        borderColor: AppColors.signOrange,
                        borderStrokeWidth: 3,
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: center,
                        width: 42,
                        height: 52,
                        child: const KayuhLogo(size: 52),
                      ),
                    ],
                  ),
                  const RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution(
                        '© OpenStreetMap contributors',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            location.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(location.region),
                        ],
                      ),
                    ),
                    Chip(
                      avatar: Icon(
                        stored ? Icons.check : Icons.download_outlined,
                        size: 16,
                      ),
                      label: Text(stored ? 'Tersimpan' : 'Belum diunduh'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Detail peta',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                SegmentedButton<_DetailLevel>(
                  segments: [
                    for (final level in _DetailLevel.values)
                      ButtonSegment(
                        value: level,
                        label: Text(level.label),
                      ),
                  ],
                  selected: {_detailLevel},
                  onSelectionChanged: progress == null
                      ? (value) {
                          setState(() => _detailLevel = value.first);
                        }
                      : null,
                ),
                const SizedBox(height: 10),
                Text(
                  '${_detailLevel.zoomLabel} · area ±25×25 km · '
                  'ukuran ±${formatNumber(location.sizeFor(_detailLevel))} MB',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                if (progress != null) ...[
                  LinearProgressIndicator(
                    value: progress,
                    minHeight: 9,
                    borderRadius: BorderRadius.circular(99),
                    backgroundColor:
                        Theme.of(context).colorScheme.outlineVariant,
                    valueColor: const AlwaysStoppedAnimation(
                      AppColors.forest,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Mengunduh simulasi… ${(progress * 100).round()}%',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ] else
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _startDownload(location),
                      icon: const Icon(Icons.download_outlined),
                      label: Text(
                        stored
                            ? 'Perbarui area ini'
                            : 'Unduh ${_detailLevel.label} · ±${formatNumber(location.sizeFor(_detailLevel))} MB',
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _storedAreaCard(_StoredArea area) {
    return KayuhCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.forest.withValues(alpha: 0.14),
          child: const Icon(
            Icons.offline_pin_outlined,
            color: AppColors.forest,
          ),
        ),
        title: Text(
          area.name,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        subtitle: Text(
          '${area.detail}\n${formatNumber(area.sizeMb)} MB · ${formatDate(area.downloadedAt)}'
          '${area.isSample ? ' · contoh' : ''}',
        ),
        isThreeLine: true,
        trailing: TextButton.icon(
          onPressed: () => _deleteArea(area),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Hapus'),
        ),
      ),
    );
  }
}
