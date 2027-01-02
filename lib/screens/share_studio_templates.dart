part of 'share_studio_screen.dart';

extension _ShareStudioTemplates on _ShareStudioScreenState {
  Widget _kayuahBrand({
    double fontSize = 18,
    Color baseColor = Colors.white,
    Color accentColor = AppColors.signOrange,
    List<Shadow>? shadows,
  }) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.4,
          color: baseColor,
          shadows: shadows,
        ),
        children: [
          const TextSpan(text: 'KA'),
          TextSpan(text: 'Y', style: TextStyle(color: accentColor)),
          const TextSpan(text: 'UA'),
          TextSpan(text: 'H', style: TextStyle(color: accentColor)),
        ],
      ),
    );
  }

  Widget _topDownRouteMap({EdgeInsets padding = const EdgeInsets.all(36)}) {
    final route = _routeLatLngs;
    const padang = LatLng(-0.9492, 100.3543);
    final hasBounds = route.length >= 2;
    return FlutterMap(
      key: ValueKey('map_${_activity.id ?? _activity.title}_${route.length}'),
      options: MapOptions(
        initialCenter: route.isNotEmpty ? route.first : padang,
        initialZoom: 14,
        initialCameraFit: hasBounds
            ? CameraFit.bounds(
                bounds: LatLngBounds.fromPoints(route),
                padding: padding,
              )
            : null,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.none,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: MapboxConfig.streetsTileUrl,
          userAgentPackageName: 'com.kayuh.kayuh',
          tileProvider: KayuhOfflineTileProvider.instance,
        ),
        if (route.length > 1)
          PolylineLayer(
            polylines: [
              if (_neonEnabled) ...[
                Polyline(
                  points: route,
                  strokeWidth: 14,
                  color: (_customRouteColor ?? const Color(0xFF00F5D4))
                      .withValues(alpha: 0.22),
                ),
                Polyline(
                  points: route,
                  strokeWidth: 8,
                  color: (_customRouteColor ?? const Color(0xFF38BDF8))
                      .withValues(alpha: 0.48),
                ),
              ],
              if (_customRouteColor == null)
                Polyline(
                  points: route,
                  strokeWidth: 4.2,
                  gradientColors: const [
                    Color(0xFF00F5D4),
                    Color(0xFF38BDF8),
                    Color(0xFFA855F7),
                    Color(0xFFFF4D6D),
                    Color(0xFFFFBE0B),
                  ],
                )
              else
                Polyline(
                  points: route,
                  strokeWidth: 4.2,
                  color: _customRouteColor!,
                ),
              if (_neonEnabled)
                Polyline(
                  points: route,
                  strokeWidth: 1.4,
                  color: Colors.white.withValues(alpha: 0.75),
                ),
            ],
          ),
      ],
    );
  }

  Widget _statColumn(String label, String value, double scale) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.85),
            fontSize: 11 * scale,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: 19 * scale,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  /// Template 1: Peta Penuh 9:16 dari atas + gradasi gelap & ringkasan bawah.
  Widget _fullMapOverlayArtwork() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        return Stack(
          fit: StackFit.expand,
          children: [
            _topDownRouteMap(padding: EdgeInsets.all(42 * scale)),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: constraints.maxHeight * 0.32,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.78),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 20 * scale,
              right: 20 * scale,
              bottom: 22 * scale,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        _modeIcon(_activity.mode),
                        color: Colors.white,
                        size: 20 * scale,
                      ),
                      SizedBox(width: 8 * scale),
                      Expanded(
                        child: Text(
                          _activity.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19 * scale,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      _kayuahBrand(fontSize: 16 * scale),
                    ],
                  ),
                  SizedBox(height: 12 * scale),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _statColumn(
                        'Jarak',
                        formatDistance(_activity.distanceMeters),
                        scale,
                      ),
                      _statColumn(
                        'Kenaikan Elev.',
                        '${_activity.elevationGainMeters.toStringAsFixed(0)} m',
                        scale,
                      ),
                      _statColumn(
                        'Waktu',
                        formatDurationLong(_activity.durationSeconds),
                        scale,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// Template 2: Kartu Peta Aspal Oranye + kotak tautan & branding Kayuah.
  Widget _asphaltMapCardArtwork() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        return Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xFF141514)),
            const Positioned.fill(
              child: CustomPaint(painter: _OrangeRibbonPainter()),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 26 * scale,
                vertical: 34 * scale,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AspectRatio(
                    aspectRatio: 1.0,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18 * scale),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _topDownRouteMap(
                            padding: EdgeInsets.all(28 * scale),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 100 * scale,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.78),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 14 * scale,
                            right: 14 * scale,
                            bottom: 12 * scale,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _statColumn(
                                  'Jarak',
                                  formatDistance(_activity.distanceMeters),
                                  scale * 0.9,
                                ),
                                _statColumn(
                                  'Kenaikan Elev.',
                                  '${_activity.elevationGainMeters.toStringAsFixed(0)} m',
                                  scale * 0.9,
                                ),
                                _statColumn(
                                  'Waktu',
                                  formatDurationLong(_activity.durationSeconds),
                                  scale * 0.9,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 24 * scale),
                  Text(
                    _activity.title,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22 * scale,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 18 * scale),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 18 * scale,
                      vertical: 10 * scale,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12 * scale),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                        width: 1.2,
                      ),
                    ),
                    child: Text(
                      'Tempel tautan stiker di sini',
                      style: TextStyle(
                        color: AppColors.signOrange,
                        fontSize: 13.5 * scale,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  SizedBox(height: 18 * scale),
                  Text(
                    'Cek aktivitas saya di',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 13 * scale,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 6 * scale),
                  _kayuahBrand(fontSize: 22 * scale),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// Template 3 & Transparan: Rute dari atas proporsional + statistik bertumpuk.
  Widget _verticalRouteStackArtwork() {
    final template = _template;
    final fg = template.foreground;
    final isTransparanAspal =
        template.transparent && template.name == 'Transparan Aspal';
    final metricFg = isTransparanAspal ? Colors.white : fg;
    final brandBaseColor = isTransparanAspal ? AppColors.asphalt : fg;
    final routeColor = _customRouteColor ?? template.accent;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final darkShadow = [
          Shadow(
            color: Colors.black.withValues(alpha: 0.78),
            blurRadius: 10,
          ),
          Shadow(
            color: Colors.black.withValues(alpha: 0.65),
            blurRadius: 3,
          ),
        ];
        final lightShadow = [
          Shadow(
            color: Colors.white.withValues(alpha: 0.90),
            blurRadius: 10,
          ),
          Shadow(
            color: Colors.white.withValues(alpha: 0.75),
            blurRadius: 3,
          ),
        ];
        final metricShadow = template.transparent
            ? (metricFg == Colors.white ? darkShadow : lightShadow)
            : null;
        final brandShadow = template.transparent
            ? (brandBaseColor == Colors.white ? darkShadow : lightShadow)
            : null;
        Widget metric(String label, String value) => Padding(
              padding: EdgeInsets.symmetric(vertical: 7 * scale),
              child: Column(
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: metricFg,
                      fontSize: 12 * scale,
                      fontWeight: FontWeight.w700,
                      shadows: metricShadow,
                    ),
                  ),
                  SizedBox(height: 1 * scale),
                  Text(
                    value,
                    style: TextStyle(
                      color: metricFg,
                      fontSize: 23 * scale,
                      fontWeight: FontWeight.w900,
                      shadows: metricShadow,
                    ),
                  ),
                ],
              ),
            );

        final content = Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 28 * scale,
                vertical: 38 * scale,
              ),
              child: CustomPaint(
                painter: RoutePainter(
                  points: _activity.points,
                  color: routeColor,
                  strokeWidth: 4.5 * scale,
                  showMarkers: false,
                  useRainbowGradient: _customRouteColor == null,
                  neonEnabled: _neonEnabled,
                ),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _kayuahBrand(
                      fontSize: 19 * scale,
                      baseColor: brandBaseColor,
                      accentColor: AppColors.signOrange,
                      shadows: brandShadow,
                    ),
                    SizedBox(height: 10 * scale),
                    metric('Jarak', formatDistance(_activity.distanceMeters)),
                    metric(
                      'Kenaikan Elev.',
                      '${_activity.elevationGainMeters.toStringAsFixed(0)} m',
                    ),
                    metric(
                      'Waktu',
                      formatDurationLong(_activity.durationSeconds),
                    ),
                    metric(
                      'Kecepatan',
                      formatSpeed(_activity.avgSpeedKmh),
                    ),
                    metric(_energyLabel, _energyValue),
                    metric(
                      'Elev Maks',
                      '${_maxElevationMeters.toStringAsFixed(0)} m',
                    ),
                  ],
                ),
              ),
            ),
          ],
        );

        if (template.transparent) return content;
        return ColoredBox(
          color: template.background ?? Colors.black,
          child: content,
        );
      },
    );
  }

}
