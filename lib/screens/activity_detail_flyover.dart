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
  double _smoothHeadingDeg = 0;
  Duration _lastElapsed = Duration.zero;
  bool _playing = true;
  bool _mapReady = false;
  bool _satellite = false;

  @override
  void initState() {
    super.initState();
    final km = widget.activity.distanceMeters / 1000;
    final durationSec = (20 + km * 1.4).clamp(22, 45).round();
    _smoothHeadingDeg = _targetHeadingDeg;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: durationSec),
    )..addListener(_onTick);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _playing = false);
      }
    });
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
    final pts = widget.route;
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
    final pts = widget.route;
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
    final pts = widget.route;
    if (pts.isEmpty) return const [];
    final pos = _controller.value * (pts.length - 1);
    final idx = pos.floor().clamp(0, pts.length - 1);
    final list = pts.sublist(0, idx + 1);
    final curr = _currentPoint;
    if (curr != null && list.isNotEmpty) list.add(curr);
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final route = widget.route;
    final start =
        route.isNotEmpty ? route.first : const LatLng(-0.9492, 100.3543);

    return Scaffold(
      backgroundColor: const Color(0xFF0E1720),
      body: Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: _mapReady ? 1.0 : 0.0),
              duration: const Duration(milliseconds: 500),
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
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: start,
                  initialZoom: 16.0,
                  backgroundColor: const Color(0xFF14202B),
                  onMapReady: () {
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
                  },
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                ),
                children: [
                  if (_satellite) ...[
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
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final curr = _currentPoint;
                      final traveled = _traveled;
                      return Stack(
                        children: [
                          if (route.length > 1)
                            PolylineLayer(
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
                                  Polyline(
                                    points: traveled,
                                    strokeWidth: 9.0,
                                    color: Colors.black.withValues(alpha: 0.65),
                                  ),
                                  Polyline(
                                    points: traveled,
                                    strokeWidth: 6.0,
                                    color: AppColors.signOrange,
                                  ),
                                ],
                              ],
                            ),
                          MarkerLayer(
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
                                  width: 26,
                                  height: 26,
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
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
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
                          icon: const Icon(
                            Icons.close,
                            color: AppColors.asphalt,
                            size: 20,
                          ),
                        ),
                      ),
                      const Spacer(),
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                            color: Colors.white,
                          ),
                          children: [
                            TextSpan(text: 'KA'),
                            TextSpan(
                              text: 'Y',
                              style: TextStyle(color: AppColors.signOrange),
                            ),
                            TextSpan(text: 'UA'),
                            TextSpan(
                              text: 'H',
                              style: TextStyle(color: AppColors.signOrange),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white,
                        child: IconButton(
                          tooltip: _satellite ? 'Peta jalan' : 'Peta satelit',
                          onPressed: () =>
                              setState(() => _satellite = !_satellite),
                          icon: Icon(
                            _satellite ? Icons.map_outlined : Icons.layers,
                            color: AppColors.asphalt,
                            size: 19,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white,
                        child: IconButton(
                          onPressed: _togglePlayPause,
                          icon: Icon(
                            _playing ? Icons.pause : Icons.play_arrow,
                            color: AppColors.asphalt,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Text(
                          '${formatDistance(widget.activity.distanceMeters * _controller.value)}  ·  '
                          '${formatDuration((widget.activity.durationSeconds * _controller.value).round())}  ·  '
                          '${widget.activity.title}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
