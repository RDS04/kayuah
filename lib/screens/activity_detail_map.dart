part of 'activity_detail_screen.dart';

extension _ActivityDetailMap on _ActivityDetailScreenState {
  Widget _buildMapCard(LatLng center, List<LatLng> route) {
    return Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 340,
                  child: Stack(
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          end: (_is3dMode &&
                                  (_replaying || _replayController.value > 0))
                              ? 1.0
                              : 0.0,
                        ),
                        duration: const Duration(milliseconds: 480),
                        curve: Curves.easeOutCubic,
                        builder: (context, tilt, child) {
                          return Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.0014)
                              ..rotateX(-0.56 * tilt),
                            child: Transform.scale(
                              scale: 1.0 + 0.24 * tilt,
                              child: child,
                            ),
                          );
                        },
                        child: FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: center,
                            initialZoom: 14,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: (_is3dMode &&
                                      (_replaying ||
                                          _replayController.value > 0))
                                  ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                                  : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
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
                                    width: 40,
                                    height: 40,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: AppColors.signOrange,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 3,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.signOrange
                                                .withValues(alpha: 0.55),
                                            blurRadius: 12,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.navigation,
                                        color: Colors.white,
                                        size: 19,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            RichAttributionWidget(
                              attributions: [
                                TextSourceAttribution(
                                  (_is3dMode &&
                                          (_replaying ||
                                              _replayController.value > 0))
                                      ? 'Esri World Imagery Â· 3D Flyover'
                                      : 'Â© OpenStreetMap contributors',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (_is3dMode &&
                          (_replaying || _replayController.value > 0))
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: 46,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.45),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              _updateState(() => _is3dMode = !_is3dMode);
                              if (!_is3dMode) {
                                try {
                                  _mapController.rotate(0);
                                } catch (_) {}
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.threed_rotation,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _is3dMode ? '3D Flyover' : '2D',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        bottom: 12,
                        child: Chip(
                          avatar: const Icon(Icons.route, size: 17),
                          label: Text(
                            (_replaying || _replayController.value > 0)
                                ? '${formatDistance(_activity.distanceMeters * _replayController.value)} Â· Elev ${_replayElevation.toStringAsFixed(0)} m'
                                : '${_activity.mode.label} Â· ${_activity.sourceLabel}',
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
