part of 'activity_detail_screen.dart';

extension _ActivityDetailMap on _ActivityDetailScreenState {
  LatLng? get _replayPoint {
    final points = _activity.points;
    if (points.isEmpty) return null;
    if (points.length == 1) {
      return LatLng(points.first.lat, points.first.lng);
    }
    final position = _replayController.value * (points.length - 1);
    final index = position.floor().clamp(0, points.length - 2);
    final fraction = position - index;
    final a = points[index];
    final b = points[index + 1];
    return LatLng(
      a.lat + (b.lat - a.lat) * fraction,
      a.lng + (b.lng - a.lng) * fraction,
    );
  }

  List<(int, int, double)> get _splits {
    final result = <(int, int, double)>[];
    final points = _activity.points;
    if (points.length < 2) return result;
    var cumulative = 0.0;
    var nextKm = 1000.0;
    var splitStart = points.first.timestamp;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      cumulative += Geolocator.distanceBetween(a.lat, a.lng, b.lat, b.lng);
      if (cumulative >= nextKm) {
        final seconds = b.timestamp.difference(splitStart).inSeconds;
        final speed = seconds == 0 ? 0.0 : 1000 / seconds * 3.6;
        result.add(((nextKm / 1000).round(), seconds, speed));
        splitStart = b.timestamp;
        nextKm += 1000;
      }
    }
    return result;
  }

  List<LatLng> get _traveledRoute {
    final pts = _route;
    if (pts.length < 2) return pts;
    final pos = _replayController.value * (pts.length - 1);
    final idx = pos.floor().clamp(0, pts.length - 2);
    final out = pts.sublist(0, idx + 1);
    final curr = _replayPoint;
    if (curr != null) out.add(curr);
    return out;
  }

  double get _targetHeading {
    final pts = _route;
    if (pts.length < 2) return 0;
    final pos = _replayController.value * (pts.length - 1);
    final idx = pos.floor().clamp(0, pts.length - 2);
    final a = pts[idx];
    final b = pts[idx + 1];
    final lat1 = a.latitude * math.pi / 180;
    final lat2 = b.latitude * math.pi / 180;
    final dLng = (b.longitude - a.longitude) * math.pi / 180;
    final y = math.sin(dLng) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  Widget _fullScreenDetailMap(
    BuildContext context, {
    required List<LatLng> route,
    required LatLng center,
    required Size screenSize,
  }) {
    final replayActive = _replaying || _inIntro || _replayController.value > 0;
    final traveled = replayActive ? _traveledRoute : const <LatLng>[];
    final map = FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: center,
        initialZoom: 14,
        minZoom: 4,
        maxZoom: 19,
        onMapReady: () {
          _mapReady = true;
          _fitRouteToVisibleArea(_sheetExtent, screenSize);
        },
        onPositionChanged: (camera, hasGesture) {
          if (hasGesture) {
            _inlineZoom = camera.zoom.clamp(4.0, 19.0);
          }
        },
        initialCameraFit: route.length >= 2
            ? CameraFit.bounds(
                bounds: LatLngBounds.fromPoints(route),
                padding: EdgeInsets.fromLTRB(
                  36,
                  92,
                  36,
                  (screenSize.height * _sheetExtent) + 28,
                ),
              )
            : null,
      ),
      children: [
        TileLayer(
          key: ValueKey(_inlineSatellite ? 'sat' : 'street'),
          urlTemplate: _inlineSatellite
              ? MapboxConfig.satelliteTileUrl
              : MapboxConfig.streetsTileUrl,
          userAgentPackageName: 'com.kayuh.kayuh',
          tileProvider: KayuhOfflineTileProvider.instance,
          panBuffer: 1,
          keepBuffer: 2,
        ),
        if (route.length > 1)
          PolylineLayer(
            polylines: [
              if (!replayActive)
                Polyline(
                  points: route,
                  strokeWidth: 5,
                  color: AppColors.signOrange,
                ),
              if (traveled.length > 1) ...[
                Polyline(
                  points: traveled,
                  strokeWidth: 14,
                  color: const Color(0xFF00F5D4).withValues(alpha: 0.24),
                ),
                Polyline(
                  points: traveled,
                  strokeWidth: 8,
                  color: const Color(0xFF38BDF8).withValues(alpha: 0.50),
                ),
                Polyline(
                  points: traveled,
                  strokeWidth: 4.5,
                  gradientColors: const [
                    Color(0xFF00F5D4),
                    Color(0xFF38BDF8),
                    Color(0xFFA855F7),
                    Color(0xFFFF4D6D),
                    Color(0xFFFFBE0B),
                  ],
                ),
              ],
            ],
          ),
        MarkerLayer(
          markers: [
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
            if (_replayPoint != null && replayActive)
              Marker(
                point: _replayPoint!,
                width: 14,
                height: 14,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF9EF01A),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.8),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF9EF01A).withValues(alpha: 0.7),
                        blurRadius: 7,
                        spreadRadius: 1.2,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const RichAttributionWidget(
          attributions: [
            TextSourceAttribution('© Mapbox © OpenStreetMap'),
          ],
        ),
      ],
    );

    final targetTilt = (replayActive && _inline3d) ? 1.0 : 0.0;
    return ClipRect(
      child: ColoredBox(
        color: _inlineSatellite
            ? const Color(0xFF0B1628)
            : const Color(0xFFDFE6EE),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: targetTilt),
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeInOutCubic,
          builder: (context, tilt, child) {
            if (tilt <= 0.001) return child!;
            final mapScale = 1.0 + 0.90 * tilt;
            final matrix = Matrix4.identity()
              ..setEntry(3, 2, 0.00080 * tilt)
              ..rotateX(-0.82 * tilt)
              ..scaleByDouble(mapScale, mapScale, 1.0, 1.0);
            final boxW = screenSize.width * (1.0 + 0.42 * tilt);
            final boxH = screenSize.height * (1.0 + 0.42 * tilt);
            return OverflowBox(
              alignment: Alignment.center,
              minWidth: boxW,
              maxWidth: boxW,
              minHeight: boxH,
              maxHeight: boxH,
              child: Transform(
                alignment: Alignment.center,
                transform: matrix,
                child: child,
              ),
            );
          },
          child: RepaintBoundary(child: map),
        ),
      ),
    );
  }

  Widget _buildInlineReplayBar() {
    final v = _replayController.value.clamp(0.0, 1.0);
    final isSat = _inlineSatellite;
    final glassFill = isSat
        ? const Color(0xFF0F172A).withValues(alpha: 0.36)
        : Colors.white.withValues(alpha: 0.38);
    final glassBorder = isSat
        ? Colors.white.withValues(alpha: 0.28)
        : Colors.white.withValues(alpha: 0.72);
    final primaryText = isSat ? Colors.white : AppColors.asphalt;
    final mutedText = isSat
        ? Colors.white.withValues(alpha: 0.78)
        : AppColors.asphalt.withValues(alpha: 0.72);
    final chipIdleBg = isSat
        ? Colors.white.withValues(alpha: 0.18)
        : AppColors.asphalt.withValues(alpha: 0.10);
    final progressBg = isSat
        ? Colors.white.withValues(alpha: 0.22)
        : AppColors.asphalt.withValues(alpha: 0.14);

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: glassFill,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: glassBorder,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isSat ? 0.24 : 0.10),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${formatDistance(_activity.distanceMeters * v)} · '
                      '${formatDuration((_activity.durationSeconds * v).round())}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: primaryText,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Text(
                    '${(v * 100).round()}%',
                    style: TextStyle(
                      color: mutedText,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: v,
                  minHeight: 4,
                  backgroundColor: progressBg,
                  valueColor:
                      const AlwaysStoppedAnimation(AppColors.signOrange),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _floatingCircleBtn(
                    icon: Icons.close_rounded,
                    tooltip: 'Tutup 3D',
                    onTap: _resetReplay,
                  ),
                  const Spacer(),
                  Material(
                    color: _inline3d ? AppColors.signOrange : chipIdleBg,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: _toggleInline3d,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Text(
                          '3D',
                          style: TextStyle(
                            color: _inline3d ? Colors.white : primaryText,
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: _speedMultiplier > 1
                        ? AppColors.signOrange
                        : chipIdleBg,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: _cycleReplaySpeed,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Text(
                          '${_speedMultiplier}x',
                          style: TextStyle(
                            color: _speedMultiplier > 1
                                ? Colors.white
                                : primaryText,
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  _floatingCircleBtn(
                    icon: _replaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    tooltip: _replaying ? 'Jeda' : 'Lanjut',
                    onTap: _toggleReplay,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _floatingCircleBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    double iconSize = 22,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.2),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, color: AppColors.asphalt, size: iconSize),
          ),
        ),
      ),
    );
  }

  Widget _highlightBanner(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: _openShareStudio,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.signOrange.withValues(alpha: 0.28),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.signOrange.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.shield_outlined,
                color: AppColors.signOrange,
                size: 19,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Telah ditambahkan ke Tahun Olahraga Anda',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Lihat sorotan & bagikan ke Studio Bagikan',
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }

  Widget _stravaStatsGrid(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final stats = _stats();
    Widget cell(_Stat s) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            children: [
              Text(
                s.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                s.unit.isEmpty ? s.value : '${s.value} ${s.unit}',
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        );
    return Column(
      children: [
        for (var row = 0; row < 3; row++)
          Row(
            children: [
              Expanded(child: cell(stats[row * 2])),
              Expanded(child: cell(stats[row * 2 + 1])),
            ],
          ),
      ],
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
