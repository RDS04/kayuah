part of 'offline_map_screen.dart';

enum _DetailLevel {
  hemat('Hemat', 'Zoom 13â€“15', 0.55),
  standar('Standar', 'Zoom 14â€“16', 1),
  detail('Detail', 'Zoom 14â€“17', 1.9);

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


const _offlineCatalog = [
    _OfflineLocation(
      id: 'padang',
      name: 'Padang & sekitarnya',
      region: 'Kota Padang Â· area gowes utama',
      lat: -0.9492,
      lng: 100.3543,
      baseSizeMb: 72,
      popular: true,
      recommended: true,
    ),
    _OfflineLocation(
      id: 'lubuk-buaya',
      name: 'Lubuk Buaya',
      region: 'Kec. Koto Tangah Â· Kota Padang',
      lat: -0.8225,
      lng: 100.3264,
      baseSizeMb: 24,
      popular: true,
    ),
    _OfflineLocation(
      id: 'koto-tangah',
      name: 'Koto Tangah',
      region: 'Kota Padang bagian utara Â· jalur BIM',
      lat: -0.8419,
      lng: 100.3358,
      baseSizeMb: 28,
    ),
    _OfflineLocation(
      id: 'tabing',
      name: 'Tabing',
      region: 'Kec. Koto Tangah Â· Kota Padang',
      lat: -0.8758,
      lng: 100.3472,
      baseSizeMb: 20,
    ),
    _OfflineLocation(
      id: 'air-tawar',
      name: 'Air Tawar',
      region: 'Kec. Padang Utara Â· Pantai & UNP',
      lat: -0.8975,
      lng: 100.3508,
      baseSizeMb: 19,
    ),
    _OfflineLocation(
      id: 'ulak-karang',
      name: 'Ulak Karang',
      region: 'Kec. Padang Utara Â· Kota Padang',
      lat: -0.9142,
      lng: 100.3497,
      baseSizeMb: 18,
    ),
    _OfflineLocation(
      id: 'siteba',
      name: 'Siteba & Nanggalo',
      region: 'Kec. Nanggalo Â· Kota Padang',
      lat: -0.8961,
      lng: 100.3717,
      baseSizeMb: 22,
    ),
    _OfflineLocation(
      id: 'kuranji',
      name: 'Kuranji & By Pass',
      region: 'Kec. Kuranji Â· Kota Padang',
      lat: -0.9036,
      lng: 100.4022,
      baseSizeMb: 26,
    ),
    _OfflineLocation(
      id: 'pauh',
      name: 'Pauh & Limau Manis',
      region: 'Kec. Pauh Â· jalur Kampus Unand',
      lat: -0.9169,
      lng: 100.4450,
      baseSizeMb: 27,
    ),
    _OfflineLocation(
      id: 'padang-barat',
      name: 'Padang Barat & Pantai Padang',
      region: 'Kec. Padang Barat Â· pusat kota',
      lat: -0.9378,
      lng: 100.3536,
      baseSizeMb: 21,
      popular: true,
    ),
    _OfflineLocation(
      id: 'padang-timur',
      name: 'Padang Timur & Andalas',
      region: 'Kec. Padang Timur Â· Kota Padang',
      lat: -0.9417,
      lng: 100.3789,
      baseSizeMb: 20,
    ),
    _OfflineLocation(
      id: 'padang-selatan',
      name: 'Padang Selatan & Teluk Bayur',
      region: 'Kec. Padang Selatan Â· Kota Padang',
      lat: -0.9781,
      lng: 100.3711,
      baseSizeMb: 23,
    ),
    _OfflineLocation(
      id: 'lubuk-begalung',
      name: 'Lubuk Begalung',
      region: 'Kec. Lubuk Begalung Â· Kota Padang',
      lat: -0.9614,
      lng: 100.4014,
      baseSizeMb: 24,
    ),
    _OfflineLocation(
      id: 'lubuk-kilangan',
      name: 'Lubuk Kilangan & Indarung',
      region: 'Kec. Lubuk Kilangan Â· jalur Sitinjau Lauik',
      lat: -0.9522,
      lng: 100.4644,
      baseSizeMb: 26,
    ),
    _OfflineLocation(
      id: 'bungus',
      name: 'Bungus Teluk Kabung',
      region: 'Kec. Bungus Â· pesisir selatan Padang',
      lat: -1.0339,
      lng: 100.4072,
      baseSizeMb: 29,
    ),
    _OfflineLocation(
      id: 'bukittinggi',
      name: 'Bukittinggi',
      region: 'Kota Bukittinggi Â· Ngarai Sianok',
      lat: -0.3050,
      lng: 100.3690,
      baseSizeMb: 54,
      popular: true,
      recommended: true,
    ),
    _OfflineLocation(
      id: 'padang-panjang',
      name: 'Padang Panjang',
      region: 'Kota Padang Panjang Â· jalur Bukittinggi',
      lat: -0.4620,
      lng: 100.4050,
      baseSizeMb: 38,
      recommended: true,
    ),
    _OfflineLocation(
      id: 'pariaman',
      name: 'Pariaman',
      region: 'Kota Pariaman Â· pesisir barat',
      lat: -0.6260,
      lng: 100.1200,
      baseSizeMb: 46,
      popular: true,
    ),
    _OfflineLocation(
      id: 'solok',
      name: 'Solok',
      region: 'Kota Solok Â· jalur Danau Singkarak',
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
      region: 'Kab. Agam Â· Kelok 44',
      lat: -0.3100,
      lng: 100.2300,
      baseSizeMb: 52,
      popular: true,
    ),
    _OfflineLocation(
      id: 'sawahlunto',
      name: 'Sawahlunto',
      region: 'Kota Sawahlunto Â· kota tambang lama',
      lat: -0.6800,
      lng: 100.7800,
      baseSizeMb: 36,
    ),
    _OfflineLocation(
      id: 'payakumbuh',
      name: 'Payakumbuh',
      region: 'Kota Payakumbuh Â· Lembah Harau',
      lat: -0.2200,
      lng: 100.6300,
      baseSizeMb: 44,
    ),
    _OfflineLocation(
      id: 'batusangkar',
      name: 'Batusangkar',
      region: 'Kab. Tanah Datar Â· Istano Basa',
      lat: -0.4600,
      lng: 100.5900,
      baseSizeMb: 41,
    ),
    _OfflineLocation(
      id: 'pesisir-selatan',
      name: 'Pesisir Selatan',
      region: 'Painan Â· pesisir selatan',
      lat: -1.3500,
      lng: 100.5700,
      baseSizeMb: 64,
      recommended: true,
    ),
    _OfflineLocation(
      id: 'lubuk-basung',
      name: 'Lubuk Basung',
      region: 'Kab. Agam Â· jalur Maninjau',
      lat: -0.3200,
      lng: 100.0500,
      baseSizeMb: 39,
    ),
    _OfflineLocation(
      id: 'dharmasraya',
      name: 'Dharmasraya',
      region: 'Pulau Punjung Â· jalur lintas Sumatera',
      lat: -1.0000,
      lng: 101.4800,
      baseSizeMb: 57,
    ),
    _OfflineLocation(
      id: 'pasaman-barat',
      name: 'Pasaman Barat',
      region: 'Simpang Empat Â· pesisir utara',
      lat: 0.0700,
      lng: 99.8200,
      baseSizeMb: 61,
    ),
    _OfflineLocation(
      id: 'mentawai',
      name: 'Mentawai',
      region: 'Tua Pejat Â· Kepulauan Mentawai',
      lat: -2.0400,
      lng: 99.5900,
      baseSizeMb: 68,
    ),
  ];
