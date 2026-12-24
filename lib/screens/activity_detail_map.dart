part of 'activity_detail_screen.dart';

extension _ActivityDetailMap on _ActivityDetailScreenState {
  Widget _buildMapCard(LatLng center, List<LatLng> route) {
    final in3dReplay =
        _is3dMode && (_replaying || _replayController.value > 0);
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(
          color: in3dReplay ? const Color(0xFF0A1118) : Colors.transparent,
          child: ClipRect(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: in3dReplay ? 1.0 : 0.0),
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              builder: (context, tilt, child) {
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0015)
                    ..rotateX(-0.58 * tilt),
                  child: Transform.scale(
                    scale: 1.0 + 0.58 * tilt,
                    child: child,
                  ),
                );
              },
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: 14,
                  initialCameraFit: route.length >= 2
                      ? CameraFit.bounds(
                          bounds: LatLngBounds.fromPoints(route),
                          padding: const EdgeInsets.fromLTRB(44, 90, 44, 240),
                        )
                      : null,
                ),
                children: [
                  if (in3dReplay) ...[
                    TileLayer(
                      urlTemplate:
                          'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                      userAgentPackageName: 'com.kayuh.kayuh',
                    ),
                    TileLayer(
                      urlTemplate:
                          'https://services.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}',
                      userAgentPackageName: 'com.kayuh.kayuh',
                    ),
                  ] else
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
                                    strokeWidth: 6,
                                    color: (_replaying ||
                                            _replayController.value > 0)
                                        ? AppColors.leaf
                                            .withValues(alpha: 0.45)
                                        : AppColors.leaf,
                                  ),
                                  if ((_replaying ||
                                          _replayController.value > 0) &&
                                      _traveledRoute.length > 1)
                                    Polyline(
                                      points: _traveledRoute,
                                      strokeWidth: 7,
                                      color: AppColors.signOrange,
                                    ),
                                ],
                              ),
                            MarkerLayer(
                              markers: [
                                for (final marker in _kmMarkers)
                                  Marker(
                                    point: marker.$2,
                                    width: 28,
                                    height: 28,
                                    child: CircleAvatar(
                                      radius: 14,
                                      backgroundColor: Colors.white,
                                      child: Text(
                                        '${marker.$1}',
                                        style: const TextStyle(
                                          color: AppColors.asphalt,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ),
                                if (route.isNotEmpty)
                                  Marker(
                                    point: route.first,
                                    width: 34,
                                    height: 34,
                                    child: const Icon(
                                      Icons.play_circle_fill,
                                      color: AppColors.forest,
                                      size: 32,
                                    ),
                                  ),
                                if (route.isNotEmpty)
                                  Marker(
                                    point: route.last,
                                    width: 34,
                                    height: 34,
                                    child: const Icon(
                                      Icons.flag,
                                      color: AppColors.signOrange,
                                      size: 32,
                                    ),
                                  ),
                                if (_replayPoint != null &&
                                    (_replaying || _replayController.value > 0))
                                  Marker(
                                    point: _replayPoint!,
                                    width: 28,
                                    height: 28,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: AppColors.signOrange,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 3.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.45),
                                            blurRadius: 8,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            RichAttributionWidget(
                              attributions: [
                                TextSourceAttribution(
                                  in3dReplay
                                      ? 'Esri World Imagery'
                                      : '© OpenStreetMap contributors',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
        if (in3dReplay)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.sizeOf(context).height * 0.22,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF0A1118),
                      const Color(0xFF162230).withValues(alpha: 0.65),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + 10,
          left: 14,
          child: CircleAvatar(
            radius: 21,
            backgroundColor: Colors.white,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(
                Icons.arrow_back_ios_new,
                color: AppColors.asphalt,
                size: 18,
              ),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + 10,
          right: 14,
          child: Column(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: Colors.white,
                child: IconButton(
                  tooltip: 'Bagikan',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ShareStudioScreen(
                          activity: _activity,
                          settings: widget.settings,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.share_outlined,
                    color: AppColors.asphalt,
                    size: 19,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              CircleAvatar(
                radius: 21,
                backgroundColor:
                    _is3dMode ? AppColors.signOrange : Colors.white,
                child: InkWell(
                  borderRadius: BorderRadius.circular(21),
                  onTap: () {
                    _updateState(() => _is3dMode = !_is3dMode);
                    if (!_is3dMode) {
                      try {
                        _mapController.rotate(0);
                      } catch (_) {}
                    }
                  },
                  child: Center(
                    child: Text(
                      '3D',
                      style: TextStyle(
                        color: _is3dMode ? Colors.white : AppColors.asphalt,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          right: 14,
          bottom: MediaQuery.sizeOf(context).height * 0.46,
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            elevation: 4,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _openFullScreenFlyover(route),
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  Icons.play_arrow,
                  color: AppColors.asphalt,
                  size: 28,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
