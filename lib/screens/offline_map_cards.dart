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
                        'Â© OpenStreetMap contributors',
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
}
