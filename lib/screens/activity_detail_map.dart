part of 'activity_detail_screen.dart';

extension _ActivityDetailMap on _ActivityDetailScreenState {
  Widget _mapPanel(
    BuildContext context, {
    required List<LatLng> route,
    required LatLng center,
    required bool dark,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 300,
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: 14,
                  initialCameraFit: route.length >= 2
                      ? CameraFit.bounds(
                          bounds: LatLngBounds.fromPoints(route),
                          padding: const EdgeInsets.all(28),
                        )
                      : null,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.kayuh.kayuh',
                  ),
                  if (route.length > 1)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: route,
                          strokeWidth: 5,
                          color: AppColors.signOrange,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      for (final marker in _kmMarkers)
                        Marker(
                          point: marker.$2,
                          width: 24,
                          height: 24,
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.asphalt.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Text(
                              '${marker.$1}',
                              style: const TextStyle(
                                color: AppColors.asphalt,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                      if (route.isNotEmpty)
                        Marker(
                          point: route.first,
                          width: 18,
                          height: 18,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.forest,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2.5,
                              ),
                            ),
                          ),
                        ),
                      if (route.isNotEmpty)
                        Marker(
                          point: route.last,
                          width: 26,
                          height: 26,
                          child: const Icon(
                            Icons.flag,
                            color: AppColors.signOrange,
                            size: 24,
                          ),
                        ),
                      if (_replayPoint != null &&
                          (_replaying || _replayController.value > 0))
                        Marker(
                          point: _replayPoint!,
                          width: 30,
                          height: 30,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.asphalt,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2.5,
                              ),
                            ),
                            child: const Icon(
                              Icons.navigation,
                              color: Colors.white,
                              size: 15,
                            ),
                          ),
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
              Positioned(
                left: 12,
                bottom: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.asphalt.withValues(alpha: 0.10),
                    ),
                  ),
                  child: Text(
                    '${_activity.mode.label} · ${_activity.sourceLabel}',
                    style: const TextStyle(
                      color: AppColors.asphalt,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _replayControls(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _activity.points.length < 2 ? null : _toggleReplay,
                style: _filledStyle(),
                icon: Icon(
                  _replaying ? Icons.pause : Icons.play_arrow,
                  size: 19,
                ),
                label: Text(
                  _replaying ? 'Jeda putar ulang' : 'Putar ulang rute',
                ),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              onPressed: _resetReplay,
              style: _outlineStyle(context),
              icon: const Icon(Icons.replay, size: 18),
              label: const Text('Ulang'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: _replayController.value,
            minHeight: 3,
            backgroundColor: scheme.outlineVariant,
            valueColor: const AlwaysStoppedAnimation(AppColors.signOrange),
          ),
        ),
      ],
    );
  }
}
