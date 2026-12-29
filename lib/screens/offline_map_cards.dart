part of 'offline_map_screen.dart';

extension _OfflineMapCards on _OfflineMapScreenState {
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
          '${location.region}\nÂ±${formatNumber(location.baseSizeMb)} MB Â· Standar',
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
                    urlTemplate: MapboxConfig.streetsTileUrl,
                    userAgentPackageName: 'com.kayuh.kayuh',
                    tileProvider: KayuhOfflineTileProvider.instance,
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
                        '© Mapbox © OpenStreetMap',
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
                          _updateState(() => _detailLevel = value.first);
                        }
                      : null,
                ),
                const SizedBox(height: 10),
                Text(
                  '${_detailLevel.zoomLabel} Â· area Â±25Ã—25 km Â· '
                  'ukuran Â±${formatNumber(location.sizeFor(_detailLevel))} MB',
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
                    'Mengunduh simulasiâ€¦ ${(progress * 100).round()}%',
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
                            : 'Unduh ${_detailLevel.label} Â· Â±${formatNumber(location.sizeFor(_detailLevel))} MB',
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
          '${area.detail}\n${formatNumber(area.sizeMb)} MB Â· ${formatDate(area.downloadedAt)}'
          '${area.isSample ? ' Â· contoh' : ''}',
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

  Widget _buildFloatingRouteCard(_OfflineLocation dest) {
    final scheme = Theme.of(context).colorScheme;
    final stored = _isStored(dest.id);
    final distText = _routeDistanceMeters != null
        ? formatDistance(_routeDistanceMeters!)
        : 'Menghitung...';
    final etaText = _routeDurationSeconds != null
        ? formatDuration(_routeDurationSeconds!)
        : (_routing ? 'Mencari rute tercepat...' : _routeMode.label);

    return Positioned(
      left: 12,
      right: 12,
      bottom: 108,
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.signOrange.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _modeIcon(_routeMode),
                color: AppColors.signOrange,
                size: 32,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    dest.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        _modeIcon(_routeMode),
                        size: 15,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$distText · $etaText',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dest.region,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: stored ? 'Tersimpan' : 'Simpan area',
              onPressed: () => _startDownload(dest),
              icon: Icon(
                stored ? Icons.bookmark : Icons.bookmark_border,
                color: stored ? AppColors.signOrange : scheme.onSurfaceVariant,
              ),
            ),
            IconButton(
              tooltip: 'Reset pencarian',
              onPressed: _resetSearch,
              icon: Icon(
                Icons.close,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomSheet(ColorScheme scheme) {
    final recommendations = _OfflineMapScreenState._catalog
        .where((location) => location.recommended && !_isStored(location.id))
        .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.12,
      minChildSize: 0.10,
      maxChildSize: 0.78,
      snap: true,
      snapSizes: const [0.12, 0.45, 0.78],
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 14,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _isOnline
                    ? 'Menjelajah ke mana saja dengan Peta'
                    : 'Peta Offline · Tanpa Internet',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _isOnline
                    ? 'Cari wilayah & tujuan di seluruh dunia atau pilih area untuk disimpan offline.'
                    : 'Koneksi internet tidak tersedia. Gunakan area peta yang sudah Anda simpan.',
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              if (_selected != null) ...[
                _selectedLocationCard(_selected!),
                const SizedBox(height: 14),
              ],
              KayuhCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Penyimpanan peta offline',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        Text(
                          '${formatNumber(_usedMb)} / ${formatNumber(_OfflineMapScreenState._capacityMb)} MB',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: AppColors.signOrange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: (_usedMb / _OfflineMapScreenState._capacityMb)
                          .clamp(0.0, 1.0),
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(99),
                      backgroundColor: scheme.outlineVariant,
                      valueColor:
                          const AlwaysStoppedAnimation(AppColors.signOrange),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_query.trim().isNotEmpty) ...[
                SectionTitle(
                  title: 'Hasil pencarian "${_query.trim()}"',
                ),
                const SizedBox(height: 8),
                if (_searchResults.isEmpty)
                  const KayuhCard(
                    child: Text('Wilayah tidak ditemukan. Coba kata kunci lain.'),
                  )
                else
                  ..._searchResults.map(_locationResultCard),
                const SizedBox(height: 16),
              ],
              const SectionTitle(title: 'Area tersimpan'),
              const SizedBox(height: 8),
              if (_storedAreas.isEmpty)
                const KayuhCard(
                  child: Text('Belum ada area tersimpan.'),
                ),
              ..._storedAreas.map(_storedAreaCard),
              if (recommendations.isNotEmpty && _query.trim().isEmpty) ...[
                const SizedBox(height: 16),
                const SectionTitle(title: 'Rekomendasi area'),
                const SizedBox(height: 8),
                ...recommendations.map(_locationResultCard),
              ],
            ],
          ),
        );
      },
    );
  }

  IconData _modeIcon(ActivityMode mode) => switch (mode) {
        ActivityMode.sepeda => Icons.directions_bike,
        ActivityMode.lari => Icons.directions_run,
        ActivityMode.jalan => Icons.directions_walk,
        ActivityMode.motor => Icons.two_wheeler,
        ActivityMode.mobil => Icons.directions_car,
      };
}
