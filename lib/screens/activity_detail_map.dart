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
                    tileProvider: KayuhOfflineTileProvider.instance,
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
                label: const Text('Putar ulang 3D'),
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

extension _FlyoverBottomControls on _FullScreen3DFlyoverPageState {
  Widget _buildFlyoverBottomBar() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final v = _controller.value;
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 6),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${formatDistance(widget.activity.distanceMeters * v)} · '
                      '${formatDuration((widget.activity.durationSeconds * v).round())} · '
                      '${widget.activity.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: _cycleTimelapseSpeed,
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _speedMultiplier > 1
                            ? AppColors.signOrange
                            : Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Timelapse ${_speedMultiplier}x',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 7,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 14,
                  ),
                ),
                child: Slider(
                  value: v,
                  activeColor: AppColors.signOrange,
                  inactiveColor: Colors.white.withValues(alpha: 0.24),
                  onChangeStart: _onScrubStart,
                  onChanged: _onScrubChanged,
                  onChangeEnd: _onScrubEnd,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
