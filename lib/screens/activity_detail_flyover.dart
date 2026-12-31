part of 'activity_detail_screen.dart';

class _FullScreen3DFlyoverPage extends StatefulWidget {
  final ActivityModel activity;
  final List<LatLng> route;

  const _FullScreen3DFlyoverPage({
    required this.activity,
    required this.route,
  });

  @override
  State<_FullScreen3DFlyoverPage> createState() =>
      _FullScreen3DFlyoverPageState();
}

class _FullScreen3DFlyoverPageState extends State<_FullScreen3DFlyoverPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final MapController _mapController = MapController();
  late final List<LatLng> _sampledRoute;
  late final int _baseDurationMs;
  double _smoothHeadingDeg = 0;
  Duration _lastElapsed = Duration.zero;
  bool _playing = true;
  bool _wasPlayingBeforeScrub = false;
  bool _mapReady = false;
  bool _satellite = true;
  bool _is3d = true;
  int _speedMultiplier = 1;

  @override
  void initState() {
    super.initState();
    _sampledRoute = _decimateRoute(widget.route, maxPoints: 480);
    final km = widget.activity.distanceMeters / 1000;
    _baseDurationMs = (24 + km * 3.0).clamp(24, 90).round() * 1000;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _baseDurationMs),
    )..addListener(_onTick);
    _smoothHeadingDeg = _targetHeadingDeg;
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _playing = false);
      }
    });
  }

  void _cycleTimelapseSpeed() {
    const speeds = [1, 2, 4, 8];
    final next = speeds[(speeds.indexOf(_speedMultiplier) + 1) % speeds.length];
    setState(() => _speedMultiplier = next);
    _controller.duration =
        Duration(milliseconds: (_baseDurationMs / next).round());
    if (_playing) {
      _lastElapsed = Duration.zero;
      _controller.forward(from: _controller.value);
    }
  }

  void _onScrubStart(double _) {
    _wasPlayingBeforeScrub = _playing;
    if (_playing) {
      _controller.stop();
      setState(() => _playing = false);
    }
  }

  void _onScrubChanged(double value) {
    _controller.value = value.clamp(0.0, 1.0);
    _smoothHeadingDeg = _targetHeadingDeg;
    _onTick();
  }

  void _onScrubEnd(double _) {
    if (_wasPlayingBeforeScrub && _controller.value < 1.0) {
      _lastElapsed = Duration.zero;
      setState(() => _playing = true);
      _controller.forward(from: _controller.value);
    }
  }

  static List<LatLng> _decimateRoute(
    List<LatLng> source, {
    required int maxPoints,
  }) {
    if (source.length <= maxPoints) return source;
    final result = <LatLng>[];
    final step = (source.length - 1) / (maxPoints - 1);
    for (var i = 0; i < maxPoints - 1; i++) {
      result.add(source[(i * step).round()]);
    }
    result.add(source.last);
    return result;
  }

  void _onTick() {
    if (!mounted || !_mapReady) return;
    final pt = _currentPoint;
    if (pt == null) return;
    final elapsed = _controller.lastElapsedDuration ?? Duration.zero;
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6)
            .clamp(0.001, 0.05);
    _lastElapsed = elapsed;

    final target = _targetHeadingDeg;
    final diff = ((target - _smoothHeadingDeg + 540.0) % 360.0) - 180.0;
    _smoothHeadingDeg += diff * (1.0 - math.exp(-3.6 * dt));

    try {
      _mapController.moveAndRotate(pt, 16.0, -_smoothHeadingDeg);
    } catch (_) {}
  }

  void _togglePlayPause() {
    if (_playing) {
      _controller.stop();
      setState(() => _playing = false);
      return;
    }
    if (_controller.value >= 1) {
      _controller.value = 0;
      _smoothHeadingDeg = _targetHeadingDeg;
    }
    _lastElapsed = Duration.zero;
    setState(() => _playing = true);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _mapController.dispose();
    super.dispose();
  }

  LatLng? get _currentPoint {
    final pts = _sampledRoute;
    if (pts.isEmpty) return null;
    if (pts.length == 1) return pts.first;
    final pos = _controller.value * (pts.length - 1);
    final idx = pos.floor().clamp(0, pts.length - 2);
    final frac = pos - idx;
    return LatLng(
      pts[idx].latitude + (pts[idx + 1].latitude - pts[idx].latitude) * frac,
      pts[idx].longitude + (pts[idx + 1].longitude - pts[idx].longitude) * frac,
    );
  }

  double get _targetHeadingDeg {
    final pts = _sampledRoute;
    if (pts.length < 2) return 0;
    final pos = _controller.value * (pts.length - 1);
    final idx = pos.floor().clamp(0, pts.length - 2);
    final lookAhead = math.max(2, (pts.length * 0.03).round());
    final nextIdx = (idx + lookAhead).clamp(idx + 1, pts.length - 1);
    final a = pts[idx];
    final b = pts[nextIdx];
    final midLatRad = ((a.latitude + b.latitude) / 2) * math.pi / 180;
    final dLng = (b.longitude - a.longitude) * math.cos(midLatRad);
    final dLat = b.latitude - a.latitude;
    if (dLng == 0 && dLat == 0) return 0;
    return math.atan2(dLng, dLat) * 180 / math.pi;
  }

  List<LatLng> get _traveled {
    final pts = _sampledRoute;
    if (pts.isEmpty) return const [];
    final pos = _controller.value * (pts.length - 1);
    final idx = pos.floor().clamp(0, pts.length - 1);
    final list = pts.sublist(0, idx + 1);
    final curr = _currentPoint;
    if (curr != null &&
        list.isNotEmpty &&
        (curr.latitude != list.last.latitude ||
            curr.longitude != list.last.longitude)) {
      list.add(curr);
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final route = _sampledRoute;
    final start =
        route.isNotEmpty ? route.first : const LatLng(-0.9492, 100.3543);

    final mapWidget = FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: start,
                  initialZoom: 16.0,
                  backgroundColor: const Color(0xFF14202B),
                  onMapReady: () {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      setState(() => _mapReady = true);
                      try {
                        _mapController.moveAndRotate(
                          start,
                          16.0,
                          -_smoothHeadingDeg,
                        );
                      } catch (_) {}
                      if (_playing && !_controller.isAnimating) {
                        _controller.forward();
                      }
                    });
                  },
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: _satellite
                        ? MapboxConfig.satelliteTileUrl
                        : MapboxConfig.streetsTileUrl,
                    userAgentPackageName: 'com.kayuh.kayuh',
                    tileProvider: KayuhOfflineTileProvider.instance,
                  ),
                  if (route.length > 1)
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final traveled = _traveled;
                        return PolylineLayer(
                          polylines: [
                            Polyline(
                              points: route,
                              strokeWidth: 4,
                              color: (_satellite
                                      ? Colors.white
                                      : AppColors.asphalt)
                                  .withValues(alpha: 0.28),
                            ),
                            if (traveled.length > 1) ...[
                      Polyline(points: traveled, strokeWidth: 16, color: const Color(0xFF00F5D4).withValues(alpha: 0.24)),
                      Polyline(points: traveled, strokeWidth: 9, color: const Color(0xFF38BDF8).withValues(alpha: 0.50)),
                      Polyline(
                        points: traveled,
                        strokeWidth: 4.8,
                        gradientColors: const [Color(0xFF00F5D4), Color(0xFF38BDF8), Color(0xFFA855F7), Color(0xFFFF4D6D), Color(0xFFFFBE0B)],
                      ),
                      Polyline(points: traveled, strokeWidth: 1.6, color: Colors.white.withValues(alpha: 0.78)),
                            ],
                          ],
                        );
                      },
                    ),
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final curr = _currentPoint;
                      return MarkerLayer(
                        markers: [
                          if (route.isNotEmpty)
                            Marker(
                              point: route.first,
                              width: 20,
                              height: 20,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF39C16C),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2.5,
                                  ),
                                ),
                              ),
                            ),
                          if (curr != null)
                            Marker(
                              point: curr,
                              width: 110,
                              height: 64,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.82),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: const Color(0xFF00F5D4).withValues(alpha: 0.7)),
                                    ),
                                    child: Text(
                                      '+${formatDistance(widget.activity.distanceMeters * _controller.value)}',
                                      style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w900),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: AppColors.signOrange,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 3),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF00F5D4).withValues(alpha: 0.8),
                                          blurRadius: 12,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              );

    return Scaffold(
      backgroundColor: const Color(0xFF0E1720),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_is3d)
            ClipRect(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.0, end: _mapReady ? 1.0 : 0.0),
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
                builder: (context, tilt, child) {
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateX(-0.36 * tilt),
                    child: Transform.scale(
                      scale: 1.0 + 0.28 * tilt,
                      child: child,
                    ),
                  );
                },
                child: mapWidget,
              ),
            )
          else
            mapWidget,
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
                      const Color(0xFF0E1720).withValues(alpha: 0.85),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white,
                        child: IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close, color: AppColors.asphalt, size: 20),
                        ),
                      ),
                      const Spacer(),
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 1.5, color: Colors.white),
                          children: [
                            TextSpan(text: 'KA'),
                            TextSpan(text: 'Y', style: TextStyle(color: AppColors.signOrange)),
                            TextSpan(text: 'UA'),
                            TextSpan(text: 'H', style: TextStyle(color: AppColors.signOrange)),
                          ],
                        ),
                      ),
                      const Spacer(),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: _is3d ? AppColors.signOrange : Colors.white,
                        child: IconButton(
                          tooltip: _is3d ? 'Mode 2D' : 'Mode 3D',
                          onPressed: () => setState(() => _is3d = !_is3d),
                          icon: Text(
                            '3D',
                            style: TextStyle(color: _is3d ? Colors.white : AppColors.asphalt, fontWeight: FontWeight.w900, fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white,
                        child: IconButton(
                          tooltip: _satellite ? 'Peta jalan' : 'Peta satelit',
                          onPressed: () => setState(() => _satellite = !_satellite),
                          icon: Icon(_satellite ? Icons.map_outlined : Icons.layers, color: AppColors.asphalt, size: 19),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white,
                        child: IconButton(
                          onPressed: _togglePlayPause,
                          icon: Icon(_playing ? Icons.pause : Icons.play_arrow, color: AppColors.asphalt, size: 20),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final liveDist =
                          widget.activity.distanceMeters * _controller.value;
                      return Column(
                        children: [
                          Text(
                            formatDistance(liveDist),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.8,
                              shadows: [Shadow(color: Colors.black54, blurRadius: 12)],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.activity.title} · ${formatDateTime(widget.activity.startTime)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 34,
                            height: 3.5,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              gradient: const LinearGradient(colors: [Color(0xFF00F5D4), AppColors.signOrange]),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const Spacer(),
                  _buildFlyoverBottomBar(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
