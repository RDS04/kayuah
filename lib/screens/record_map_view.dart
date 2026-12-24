part of 'record_screen.dart';

extension _RecordMapView on _RecordScreenState {
  Widget _buildMapLayer(
    RecordingController c,
    List<LatLng> route,
    double chipBottom,
  ) {
    return Positioned.fill(
                      child: Padding(
                        padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius: BorderRadius.zero,
                    child: Stack(
                      children: [
                        ColoredBox(
                          color: _is3dMap
                              ? const Color(0xFF0A1118)
                              : Colors.transparent,
                          child: ClipRect(
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                end: _is3dMap ? 1.0 : 0.0,
                              ),
                              duration: const Duration(milliseconds: 460),
                              curve: Curves.easeOutCubic,
                              builder: (context, tilt, child) {
                                return Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.identity()
                                    ..setEntry(3, 2, 0.0015)
                                    ..rotateX(-0.56 * tilt),
                                  child: Transform.scale(
                                    scale: 1.0 + 0.58 * tilt,
                                    child: child,
                                  ),
                                );
                              },
                              child: FlutterMap(
                                  mapController: _mapController,
                                  options: MapOptions(
                                    initialCenter: _currentLatLng,
                                    initialZoom: 16.5,
                                    onMapReady: () {
                                      _smoothRotation = -_activeHeading;
                                      _mapRotation = _smoothRotation;
                                      if (_controller.currentPosition != null) {
                                        _followMap();
                                      } else if (_compassFollow) {
                                        try {
                                          _mapController.rotate(_smoothRotation);
                                        } catch (_) {}
                                      }
                                    },
                                    onPositionChanged: (camera, hasGesture) {
                                      if ((camera.rotation - _mapRotation)
                                              .abs() >
                                          0.5) {
                                        _updateState(
                                            () => _mapRotation = camera.rotation);
                                      }
                                      if (hasGesture && _followPosition) {
                                        _updateState(() {
                                          _followPosition = false;
                                          _compassFollow = false;
                                        });
                                      }
                                    },
                                  ),
                                  children: [
                                    if (_satelliteMode) ...[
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
                                    CircleLayer(
                                      circles: [
                                        CircleMarker(
                                          point: _currentLatLng,
                                          radius: 16 + (_pulsePhase * 28),
                                          useRadiusInMeter: true,
                                          color: const Color(0xFF1E6BF1)
                                              .withValues(
                                            alpha: (1 - _pulsePhase) * 0.24,
                                          ),
                                          borderColor: const Color(0xFF1E6BF1)
                                              .withValues(
                                            alpha: (1 - _pulsePhase) * 0.55,
                                          ),
                                          borderStrokeWidth: 2,
                                        ),
                                      ],
                                    ),
                                    if (route.length > 1)
                                      PolylineLayer(
                                        polylines: [
                                          Polyline(
                                            points: route,
                                            strokeWidth: 6,
                                            color: AppColors.leaf,
                                          ),
                                        ],
                                      ),
                                    MarkerLayer(
                                      markers: [
                                        if (route.isNotEmpty)
                                          Marker(
                                            point: route.first,
                                            width: 30,
                                            height: 30,
                                            child: const Icon(
                                              Icons.play_circle_fill,
                                              color: AppColors.forest,
                                              size: 28,
                                            ),
                                          ),
                                        Marker(
                                          point: _currentLatLng,
                                          width: 84,
                                          height: 84,
                                          child: Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              Transform.rotate(
                                                angle: (_activeHeading +
                                                        _mapRotation) *
                                                    math.pi /
                                                    180,
                                                child: const SizedBox(
                                                  width: 84,
                                                  height: 84,
                                                  child: CustomPaint(
                                                    painter:
                                                        _DirectionalConePainter(),
                                                  ),
                                                ),
                                              ),
                                              Transform.scale(
                                                scale: 1.0 +
                                                    (0.08 *
                                                        (0.5 -
                                                            (_pulsePhase - 0.5)
                                                                .abs()) *
                                                        2),
                                                child: Container(
                                                  width: 36,
                                                  height: 36,
                                                  decoration: BoxDecoration(
                                                    color: AppColors.signOrange,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: Colors.white,
                                                      width: 3,
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.black
                                                            .withValues(
                                                          alpha: 0.25,
                                                        ),
                                                        blurRadius: 8,
                                                      ),
                                                    ],
                                                  ),
                                                  child: Icon(
                                                    _iconForMode(c.mode),
                                                    color: Colors.white,
                                                    size: 18,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    RichAttributionWidget(
                                      attributions: [
                                        TextSourceAttribution(
                                          _satelliteMode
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
                          if (_is3dMap)
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              height: 90,
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        const Color(0xFF0A1118)
                                            .withValues(alpha: 0.78),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                              Positioned(
                                top: 12,
                                left: 12,
                                right: 72,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF141916)
                                        .withValues(alpha: 0.90),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.12),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.22),
                                        blurRadius: 14,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: (c.state == RecordingState.recording
                                                  ? AppColors.signOrange
                                                  : const Color(0xFF39C16C))
                                              .withValues(alpha: 0.18),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                          c.isAutoPaused
                                              ? Icons.traffic_outlined
                                              : _iconForMode(c.mode),
                                          color: c.state == RecordingState.recording
                                              ? AppColors.signOrangeSoft
                                              : const Color(0xFF4BE084),
                                          size: 19,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _guidanceTitle.toUpperCase(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 12.5,
                                                letterSpacing: 0.8,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              _guidanceSubtitle,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white70,
                                                fontSize: 11.5,
                                                height: 1.25,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 12,
                                right: 12,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _CompassDial(
                                      rotationDeg: _mapRotation,
                                      compassActive: _compassFollow,
                                      onTap: () {
                                        _updateState(() {
                                          _compassFollow = !_compassFollow;
                                          _followPosition = true;
                                          if (!_compassFollow) {
                                            _smoothRotation = 0;
                                            _mapRotation = 0;
                                          }
                                        });
                                        if (_compassFollow) {
                                          _recenter();
                                        } else {
                                          try {
                                            _mapController.rotate(0);
                                          } catch (_) {}
                                        }
                                      },
                                    ),
                                    const SizedBox(height: 12),
                                    _MapCircleButton(
                                      tooltip: _satelliteMode
                                          ? 'Peta jalan (OSM)'
                                          : 'Peta satelit',
                                      active: _satelliteMode,
                                      onTap: () => _updateState(
                                        () => _satelliteMode = !_satelliteMode,
                                      ),
                                      child: Icon(
                                        _satelliteMode
                                            ? Icons.map_outlined
                                            : Icons.layers_outlined,
                                        size: 21,
                                        color: _satelliteMode
                                            ? AppColors.signOrange
                                            : AppColors.asphalt,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _MapCircleButton(
                                      tooltip:
                                          _is3dMap ? 'Tampilan 2D' : 'Tampilan 3D',
                                      active: _is3dMap,
                                      onTap: () => _updateState(
                                        () => _is3dMap = !_is3dMap,
                                      ),
                                      child: Text(
                                        '3D',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                          color: _is3dMap
                                              ? AppColors.signOrange
                                              : AppColors.asphalt,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _MapCircleButton(
                                      tooltip: 'Pusatkan ke posisi saya',
                                      active: _followPosition,
                                      onTap: _centerOnMe,
                                      child: Icon(
                                        Icons.my_location,
                                        size: 21,
                                        color: _followPosition
                                            ? AppColors.signOrange
                                            : AppColors.asphalt,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _MapCircleButton(
                                      tooltip: 'Pusatkan & Kompas',
                                      active: _compassFollow && _followPosition,
                                      onTap: _recenter,
                                      child: Icon(
                                        _compassFollow
                                            ? Icons.explore
                                            : Icons.explore_outlined,
                                        size: 22,
                                        color: _compassFollow
                                            ? AppColors.signOrange
                                            : AppColors.asphalt,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _MapCircleButton(
                                      tooltip: _isFullScreen
                                          ? 'Keluar layar penuh'
                                          : 'Peta layar penuh',
                                      active: _isFullScreen,
                                      onTap: () => _updateState(
                                        () => _isFullScreen = !_isFullScreen,
                                      ),
                                      child: Icon(
                                        _isFullScreen
                                            ? Icons.fullscreen_exit
                                            : Icons.fullscreen,
                                        size: 21,
                                        color: _isFullScreen
                                            ? AppColors.signOrange
                                            : AppColors.asphalt,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Positioned(
                                left: 12,
                                bottom: chipBottom,
                                child: Chip(
                                  avatar: Icon(
                                    switch (c.state) {
                                      RecordingState.recording =>
                                        Icons.fiber_manual_record,
                                      RecordingState.autoPaused =>
                                        Icons.pause_circle_outline,
                                      RecordingState.paused =>
                                        Icons.pause_circle_outline,
                                      RecordingState.idle => Icons.gps_fixed,
                                    },
                                    size: 16,
                                    color: c.state == RecordingState.recording
                                        ? AppColors.signOrange
                                        : AppColors.forest,
                                  ),
                                  label: Text(
                                    switch (c.state) {
                                      RecordingState.idle => 'Siap · GPS',
                                      RecordingState.recording => 'Merekam',
                                      RecordingState.paused => 'Jeda manual',
                                      RecordingState.autoPaused =>
                                        'Jeda otomatis',
                                    },
                                  ),
                                ),
                              ),
                              if (c.isAutoPaused)
                                Positioned(
                                  left: 12,
                                  right: 12,
                                  bottom: chipBottom + 46,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.asphalt,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(
                                          Icons.traffic,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            'Jeda otomatis — berhenti. Waktu dan kilometer berhenti; jalan lagi untuk lanjut.',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                              height: 1.35,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
  }
}
