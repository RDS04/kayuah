part of 'share_studio_screen.dart';

extension _ShareStudioStravaTemplates on _ShareStudioScreenState {
  Color get _stravaFg => _transparentTextDark ? Colors.black : Colors.white;

  List<Shadow> _stravaShadows(double scale) {
    if (_transparentTextDark) {
      return [
        Shadow(
          color: const Color.fromARGB(230, 255, 255, 255),
          blurRadius: 12 * scale,
        ),
        Shadow(
          color: const Color.fromARGB(255, 255, 255, 255),
          blurRadius: 4 * scale,
        ),
        Shadow(
          color: const Color.fromARGB(255, 255, 255, 255),
          blurRadius: 2 * scale,
        ),
      ];
    }
    return [
      Shadow(
        color: const Color.fromARGB(255, 0, 0, 0),
        blurRadius: 10 * scale,
      ),
      Shadow(
        color: const Color.fromARGB(255, 0, 0, 0),
        blurRadius: 3 * scale,
      ),
    ];
  }

  List<(String, String)> get _sixMetrics => [
        ('Jarak', formatDistance(_activity.distanceMeters)),
        ('Kenaikan Elev.', '${_activity.elevationGainMeters.toStringAsFixed(0)} m'),
        (_activity.isVehicle ? 'BBM' : 'Kal', _energyValue),
        ('Waktu', formatDurationLong(_activity.durationSeconds)),
        ('Kecepatan', formatSpeed(_activity.avgSpeedKmh)),
        ('Elev Maks', '${_maxElevationMeters.toStringAsFixed(0)} m'),
      ];

  String get _dayNameId {
    const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    return days[(_activity.startTime.weekday - 1).clamp(0, 6)];
  }

  String get _shortDateId {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final t = _activity.startTime;
    return '${t.day} ${months[(t.month - 1).clamp(0, 11)]}';
  }

  String get _fullUpperDateId => '${_shortDateId.toUpperCase()} ${_activity.startTime.year}';

  String get _startClock {
    final t = _activity.startTime;
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  String get _locationLabel {
    final title = _activity.title.trim();
    if (title.contains('·')) {
      final after = title.split('·').last.trim();
      if (after.isNotEmpty) return after;
    }
    return 'Sumatera Barat';
  }

  Widget _stravaRouteBox(double scale, {double strokeWidth = 4.2}) {
    return CustomPaint(
      painter: RoutePainter(
        points: _activity.points,
        color: _customRouteColor ?? AppColors.signOrange,
        strokeWidth: strokeWidth * scale,
        showMarkers: false,
        useRainbowGradient: false,
        neonEnabled: _neonEnabled,
      ),
      child: const SizedBox.expand(),
    );
  }

  Widget _medalBadge({
    required double scale,
    required String label,
    required Color medalColor,
    required Color textColor,
    required Color rayColor,
  }) {
    return SizedBox(
      width: 146 * scale,
      height: 68 * scale,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(146 * scale, 52 * scale),
            painter: _MedalRayPainter(color: rayColor),
          ),
          Container(
            width: 56 * scale,
            height: 56 * scale,
            decoration: BoxDecoration(
              color: medalColor,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: textColor,
                fontSize: 21 * scale,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stravaMetricCol(
    String label,
    String value,
    double scale, {
    double labelSize = 10.5,
    double valueSize = 17,
    CrossAxisAlignment align = CrossAxisAlignment.start,
    bool uppercase = false,
  }) {
    final fg = _stravaFg;
    final shadows = _stravaShadows(scale);
    return Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          uppercase ? label.toUpperCase() : label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: fg,
            fontSize: labelSize * scale,
            fontWeight: FontWeight.w700,
            shadows: shadows,
          ),
        ),
        SizedBox(height: 1.5 * scale),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: fg,
            fontSize: valueSize * scale,
            fontWeight: FontWeight.w900,
            fontFeatures: const [FontFeature.tabularFigures()],
            shadows: shadows,
          ),
        ),
      ],
    );
  }

  // 1. Kartu Peta
  Widget _kartuPetaStravaArtwork() {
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
                horizontal: 22 * scale,
                vertical: 30 * scale,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AspectRatio(
                    aspectRatio: 1.0,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14 * scale),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _topDownRouteMap(padding: EdgeInsets.all(24 * scale)),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 82 * scale,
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
                            left: 12 * scale,
                            right: 12 * scale,
                            bottom: 10 * scale,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _statColumn(
                                  'Jarak',
                                  formatDistance(_activity.distanceMeters),
                                  scale * 0.85,
                                ),
                                _statColumn(
                                  'Kenaikan Elev.',
                                  '${_activity.elevationGainMeters.toStringAsFixed(0)} m',
                                  scale * 0.85,
                                ),
                                _statColumn(
                                  'Waktu',
                                  formatDurationLong(_activity.durationSeconds),
                                  scale * 0.85,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 20 * scale),
                  Text(
                    _activity.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20 * scale,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 14 * scale),
                  CustomPaint(
                    painter: _DashedBoxPainter(
                      color: AppColors.signOrange,
                      radius: 8 * scale,
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16 * scale,
                        vertical: 9 * scale,
                      ),
                      child: Text(
                        'Tempel tautan stiker di sini',
                        style: TextStyle(
                          color: AppColors.signOrange,
                          fontSize: 12 * scale,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 16 * scale),
                  Text(
                    'Cek aktivitas saya di',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 12.5 * scale,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 6 * scale),
                  _kayuahBrand(fontSize: 21 * scale),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  // 2. Peta Penuh
  Widget _petaPenuhStravaArtwork() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        return Stack(
          fit: StackFit.expand,
          children: [
            _topDownRouteMap(padding: EdgeInsets.all(36 * scale)),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: constraints.maxHeight * 0.28,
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
              left: 18 * scale,
              right: 18 * scale,
              bottom: 20 * scale,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _activity.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18 * scale,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      _kayuahBrand(fontSize: 16 * scale),
                    ],
                  ),
                  SizedBox(height: 10 * scale),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _statColumn('Jarak', formatDistance(_activity.distanceMeters), scale),
                      _statColumn('Kenaikan Elev.', '${_activity.elevationGainMeters.toStringAsFixed(0)} m', scale),
                      _statColumn('Waktu', formatDurationLong(_activity.durationSeconds), scale),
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

  // 3. Kenaikan Elevasi (PR)
  Widget _kenaikanElevasiArtwork() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _medalBadge(
                scale: scale,
                label: 'PR',
                medalColor: const Color(0xFFF2B705),
                textColor: Colors.black,
                rayColor: const Color(0xFFF2B705),
              ),
              SizedBox(height: 16 * scale),
              Text(
                'Kenaikan Elevasi',
                style: TextStyle(color: fg, fontSize: 15 * scale, fontWeight: FontWeight.w800, shadows: shadows),
              ),
              SizedBox(height: 6 * scale),
              Text(
                '${_activity.elevationGainMeters.toStringAsFixed(0)} m',
                style: TextStyle(color: fg, fontSize: 38 * scale, fontWeight: FontWeight.w900, shadows: shadows),
              ),
              SizedBox(height: 4 * scale),
              Text(
                formatDistance(_activity.distanceMeters),
                style: TextStyle(color: fg, fontSize: 14 * scale, fontWeight: FontWeight.w700, shadows: shadows),
              ),
              SizedBox(height: 20 * scale),
              _kayuahBrand(fontSize: 16 * scale, baseColor: fg, shadows: shadows),
            ],
          ),
        );
      },
    );
  }

  // 4. Bersepeda Terpanjang
  Widget _bersepedaTerpanjangArtwork() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _medalBadge(
                scale: scale,
                label: '2',
                medalColor: const Color(0xFF9EA7B0),
                textColor: const Color(0xFF1A1D20),
                rayColor: const Color(0xFF9EA7B0),
              ),
              SizedBox(height: 16 * scale),
              Text(
                '${_activity.mode.activityVerb} Terpanjang',
                textAlign: TextAlign.center,
                style: TextStyle(color: fg, fontSize: 15 * scale, fontWeight: FontWeight.w800, shadows: shadows),
              ),
              SizedBox(height: 6 * scale),
              Text(
                formatDistance(_activity.distanceMeters),
                style: TextStyle(color: fg, fontSize: 38 * scale, fontWeight: FontWeight.w900, shadows: shadows),
              ),
              SizedBox(height: 4 * scale),
              Text(
                formatDurationLong(_activity.durationSeconds),
                style: TextStyle(color: fg, fontSize: 14 * scale, fontWeight: FontWeight.w700, shadows: shadows),
              ),
              SizedBox(height: 20 * scale),
              _kayuahBrand(fontSize: 16 * scale, baseColor: fg, shadows: shadows),
            ],
          ),
        );
      },
    );
  }

  // 5. 20K
  Widget _twentyKArtwork() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _medalBadge(
                scale: scale,
                label: '2',
                medalColor: const Color(0xFF9EA7B0),
                textColor: const Color(0xFF1A1D20),
                rayColor: const Color(0xFF9EA7B0),
              ),
              SizedBox(height: 16 * scale),
              Text(
                '20K',
                style: TextStyle(color: fg, fontSize: 16 * scale, fontWeight: FontWeight.w800, shadows: shadows),
              ),
              SizedBox(height: 6 * scale),
              Text(
                formatDurationLong(_activity.durationSeconds),
                style: TextStyle(color: fg, fontSize: 36 * scale, fontWeight: FontWeight.w900, shadows: shadows),
              ),
              SizedBox(height: 4 * scale),
              Text(
                formatSpeed(_activity.avgSpeedKmh),
                style: TextStyle(color: fg, fontSize: 14 * scale, fontWeight: FontWeight.w700, shadows: shadows),
              ),
              SizedBox(height: 20 * scale),
              _kayuahBrand(fontSize: 16 * scale, baseColor: fg, shadows: shadows),
            ],
          ),
        );
      },
    );
  }

  // 6. Pendakian Terbesar
  Widget _pendakianTerbesarArtwork() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _medalBadge(
                scale: scale,
                label: 'PR',
                medalColor: const Color(0xFFF2B705),
                textColor: Colors.black,
                rayColor: const Color(0xFFF2B705),
              ),
              SizedBox(height: 16 * scale),
              Text(
                'Pendakian Terbesar',
                style: TextStyle(color: fg, fontSize: 15 * scale, fontWeight: FontWeight.w800, shadows: shadows),
              ),
              SizedBox(height: 6 * scale),
              Text(
                '${_maxElevationMeters.toStringAsFixed(0)} m',
                style: TextStyle(color: fg, fontSize: 38 * scale, fontWeight: FontWeight.w900, shadows: shadows),
              ),
              SizedBox(height: 20 * scale),
              _kayuahBrand(fontSize: 16 * scale, baseColor: fg, shadows: shadows),
            ],
          ),
        );
      },
    );
  }

  // 7. Waktu Mulai
  Widget _waktuMulaiArtwork() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'WAKTU MULAI',
                style: TextStyle(
                  color: fg,
                  fontSize: 12 * scale,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  shadows: shadows,
                ),
              ),
              SizedBox(height: 10 * scale),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 20 * scale, vertical: 10 * scale),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: fg, width: 2 * scale),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_modeIcon(_activity.mode), color: AppColors.signOrange, size: 28 * scale),
                    SizedBox(width: 10 * scale),
                    Text(
                      _startClock,
                      style: TextStyle(
                        color: fg,
                        fontSize: 34 * scale,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        shadows: shadows,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16 * scale),
              _kayuahBrand(fontSize: 16 * scale, baseColor: fg, shadows: shadows),
            ],
          ),
        );
      },
    );
  }

  // 8. Lokasi
  Widget _lokasiArtwork() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 26 * scale),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(_modeIcon(_activity.mode), color: AppColors.signOrange, size: 26 * scale),
                    SizedBox(width: 10 * scale),
                    Expanded(
                      child: Text(
                        _locationLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: fg,
                          fontSize: 22 * scale,
                          fontWeight: FontWeight.w900,
                          shadows: shadows,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8 * scale),
                Container(height: 1.8 * scale, color: fg),
                SizedBox(height: 10 * scale),
                _kayuahBrand(fontSize: 14 * scale, baseColor: fg, shadows: shadows),
              ],
            ),
          ),
        );
      },
    );
  }

  // 9. Statistik 3
  Widget _statistik3Artwork() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 22 * scale),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _kayuahBrand(fontSize: 15 * scale, baseColor: fg, shadows: shadows),
                SizedBox(height: 12 * scale),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _stravaMetricCol('Jarak', formatDistance(_activity.distanceMeters), scale),
                    _stravaMetricCol('Kenaikan Elev.', '${_activity.elevationGainMeters.toStringAsFixed(0)} m', scale),
                    _stravaMetricCol('Waktu', formatDurationLong(_activity.durationSeconds), scale),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 10. Statistik 6
  Widget _statistik6Artwork() {
    final metrics = _sixMetrics;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 22 * scale),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _kayuahBrand(fontSize: 15 * scale, baseColor: fg, shadows: shadows),
                SizedBox(height: 12 * scale),
                for (var row = 0; row < 2; row++) ...[
                  Row(
                    children: [
                      for (var col = 0; col < 3; col++)
                        Expanded(
                          child: _stravaMetricCol(
                            metrics[row * 3 + col].$1,
                            metrics[row * 3 + col].$2,
                            scale,
                            labelSize: 9.5,
                            valueSize: 15,
                          ),
                        ),
                    ],
                  ),
                  if (row == 0) SizedBox(height: 12 * scale),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // 11. Rute + Statistik
  Widget _ruteStatistikArtwork() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Padding(
          padding: EdgeInsets.fromLTRB(22 * scale, 40 * scale, 22 * scale, 32 * scale),
          child: Column(
            children: [
              Expanded(child: _stravaRouteBox(scale)),
              SizedBox(height: 16 * scale),
              _kayuahBrand(fontSize: 16 * scale, baseColor: fg, shadows: shadows),
              SizedBox(height: 12 * scale),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _stravaMetricCol('Jarak', formatDistance(_activity.distanceMeters), scale),
                  _stravaMetricCol('Kenaikan Elev.', '${_activity.elevationGainMeters.toStringAsFixed(0)} m', scale),
                  _stravaMetricCol('Waktu', formatDurationLong(_activity.durationSeconds), scale),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // 12. Rute Saja
  Widget _ruteSajaArtwork() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Padding(
          padding: EdgeInsets.fromLTRB(28 * scale, 46 * scale, 28 * scale, 34 * scale),
          child: Column(
            children: [
              Expanded(child: _stravaRouteBox(scale, strokeWidth: 4.8)),
              SizedBox(height: 18 * scale),
              _kayuahBrand(fontSize: 16 * scale, baseColor: fg, shadows: shadows),
            ],
          ),
        );
      },
    );
  }

  // 13. Tiket Minggu
  Widget _tiketMingguArtwork() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Center(
          child: CustomPaint(
            painter: _TicketBorderPainter(color: fg, strokeWidth: 2 * scale),
            child: Padding(
              padding: EdgeInsets.fromLTRB(28 * scale, 24 * scale, 28 * scale, 32 * scale),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _kayuahBrand(fontSize: 17 * scale, baseColor: fg, shadows: shadows),
                  SizedBox(height: 18 * scale),
                  Icon(_modeIcon(_activity.mode), color: AppColors.signOrange, size: 42 * scale),
                  SizedBox(height: 14 * scale),
                  Text(
                    _dayNameId,
                    style: TextStyle(color: fg, fontSize: 22 * scale, fontWeight: FontWeight.w900, shadows: shadows),
                  ),
                  SizedBox(height: 2 * scale),
                  Text(
                    _shortDateId,
                    style: TextStyle(color: fg, fontSize: 13 * scale, fontWeight: FontWeight.w700, shadows: shadows),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // 14. Rute Teks Kanan
  Widget _ruteTeksKananArtwork() {
    final metrics = _sixMetrics;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Padding(
          padding: EdgeInsets.fromLTRB(20 * scale, 34 * scale, 20 * scale, 34 * scale),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _kayuahBrand(fontSize: 15 * scale, baseColor: fg, shadows: shadows),
              SizedBox(height: 16 * scale),
              Expanded(
                child: Row(
                  children: [
                    Expanded(flex: 3, child: _stravaRouteBox(scale)),
                    SizedBox(width: 12 * scale),
                    Expanded(
                      flex: 2,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final m in metrics)
                            _stravaMetricCol(
                              m.$1,
                              m.$2,
                              scale,
                              labelSize: 9.5,
                              valueSize: 14,
                              align: CrossAxisAlignment.end,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // 15. Daftar Rute (titik-titik penghubung)
  Widget _daftarRuteArtwork() {
    final metrics = _sixMetrics;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Padding(
          padding: EdgeInsets.fromLTRB(22 * scale, 30 * scale, 22 * scale, 26 * scale),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _stravaRouteBox(scale)),
              SizedBox(height: 14 * scale),
              _kayuahBrand(fontSize: 15 * scale, baseColor: fg, shadows: shadows),
              SizedBox(height: 8 * scale),
              for (final m in metrics)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 2.5 * scale),
                  child: Row(
                    children: [
                      Text(
                        m.$1,
                        style: TextStyle(color: fg, fontSize: 11.5 * scale, fontWeight: FontWeight.w700, shadows: shadows),
                      ),
                      Expanded(
                        child: Text(
                          " ${'.' * 40} ",
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: TextStyle(color: fg.withValues(alpha: 0.7), fontSize: 11 * scale, letterSpacing: 1.5, shadows: shadows),
                        ),
                      ),
                      Text(
                        m.$2,
                        style: TextStyle(color: fg, fontSize: 12 * scale, fontWeight: FontWeight.w900, fontFeatures: const [FontFeature.tabularFigures()], shadows: shadows),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // 16. Daftar Bawah
  Widget _daftarBawahArtwork() {
    final metrics = _sixMetrics;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Padding(
          padding: EdgeInsets.fromLTRB(22 * scale, 20 * scale, 22 * scale, 28 * scale),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _kayuahBrand(fontSize: 16 * scale, baseColor: fg, shadows: shadows),
              SizedBox(height: 10 * scale),
              for (final m in metrics)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 3 * scale),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(m.$1, style: TextStyle(color: fg, fontSize: 12.5 * scale, fontWeight: FontWeight.w700, shadows: shadows)),
                      Text(m.$2, style: TextStyle(color: fg, fontSize: 13 * scale, fontWeight: FontWeight.w900, fontFeatures: const [FontFeature.tabularFigures()], shadows: shadows)),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // 17. Vertikal Rute
  Widget _vertikalRuteArtwork() {
    final metrics = _sixMetrics;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 28 * scale, vertical: 34 * scale),
              child: _stravaRouteBox(scale),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _kayuahBrand(fontSize: 17 * scale, baseColor: fg, shadows: shadows),
                  SizedBox(height: 10 * scale),
                  for (final m in metrics) ...[
                    _stravaMetricCol(m.$1, m.$2, scale, labelSize: 10.5, valueSize: 20, align: CrossAxisAlignment.center),
                    SizedBox(height: 8 * scale),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  // 18. Vertikal Tengah (tanpa rute)
  Widget _vertikalTengahArtwork() {
    final metrics = _sixMetrics;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _kayuahBrand(fontSize: 17 * scale, baseColor: fg, shadows: shadows),
              SizedBox(height: 12 * scale),
              for (final m in metrics) ...[
                _stravaMetricCol(m.$1, m.$2, scale, labelSize: 10.5, valueSize: 20, align: CrossAxisAlignment.center),
                SizedBox(height: 8 * scale),
              ],
            ],
          ),
        );
      },
    );
  }

  // 19. Kapsul (8 kapsul 2x4)
  Widget _kapsulArtwork() {
    final metrics = _sixMetrics;
    final pills = <Widget Function(double, Color, List<Shadow>)>[
      (s, fg, sh) => _kayuahBrand(fontSize: 11 * s, baseColor: fg, shadows: sh),
      (s, fg, sh) => Text(_fullUpperDateId, style: TextStyle(color: fg, fontSize: 10 * s, fontWeight: FontWeight.w800, shadows: sh)),
      for (final m in metrics)
        (s, fg, sh) => Text(
              '${m.$1.toUpperCase()} ${m.$2.toUpperCase()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: 9.2 * s, fontWeight: FontWeight.w800, shadows: sh),
            ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 18 * scale),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var r = 0; r < 4; r++) ...[
                  Row(
                    children: [
                      for (var c = 0; c < 2; c++) ...[
                        Expanded(
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 10 * scale, vertical: 8 * scale),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: fg, width: 1.5 * scale),
                            ),
                            alignment: Alignment.center,
                            child: pills[r * 2 + c](scale, fg, shadows),
                          ),
                        ),
                        if (c == 0) SizedBox(width: 8 * scale),
                      ],
                    ],
                  ),
                  if (r < 3) SizedBox(height: 8 * scale),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // 20. Besar 3 + Rute
  Widget _besar3RuteArtwork() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 340).clamp(0.75, 1.15);
        final fg = _stravaFg;
        final shadows = _stravaShadows(scale);
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 34 * scale, horizontal: 20 * scale),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _stravaMetricCol('Jarak', formatDistance(_activity.distanceMeters), scale, labelSize: 12, valueSize: 32, align: CrossAxisAlignment.center),
              SizedBox(height: 18 * scale),
              _stravaMetricCol('Kenaikan Elev.', '${_activity.elevationGainMeters.toStringAsFixed(0)} m', scale, labelSize: 12, valueSize: 32, align: CrossAxisAlignment.center),
              SizedBox(height: 18 * scale),
              _stravaMetricCol('Waktu', formatDurationLong(_activity.durationSeconds), scale, labelSize: 12, valueSize: 32, align: CrossAxisAlignment.center),
              SizedBox(height: 22 * scale),
              SizedBox(
                width: 90 * scale,
                height: 110 * scale,
                child: _stravaRouteBox(scale, strokeWidth: 3.6),
              ),
              SizedBox(height: 12 * scale),
              _kayuahBrand(fontSize: 15 * scale, baseColor: fg, shadows: shadows),
            ],
          ),
        );
      },
    );
  }
}

class _MedalRayPainter extends CustomPainter {
  final Color color;
  const _MedalRayPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.square;
    final cy = size.height / 2;
    for (var i = -2; i <= 2; i++) {
      final yOff = i * (size.height * 0.16);
      final tilt = i * 2.5;
      // Kiri
      canvas.drawLine(Offset(2, cy + yOff + tilt), Offset(size.width * 0.22, cy + yOff), p);
      // Kanan
      canvas.drawLine(Offset(size.width - 2, cy + yOff + tilt), Offset(size.width * 0.78, cy + yOff), p);
    }
  }

  @override
  bool shouldRepaint(_MedalRayPainter oldDelegate) => oldDelegate.color != color;
}

class _DashedBoxPainter extends CustomPainter {
  final Color color;
  final double radius;
  const _DashedBoxPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final end = (d + 7).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
        d += 12;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBoxPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

class _TicketBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  const _TicketBorderPainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    const toothH = 8.0;
    const toothCount = 9;
    final toothW = size.width / toothCount;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - toothH);
    for (var i = toothCount; i > 0; i--) {
      final xMid = (i - 0.5) * toothW;
      final xLeft = (i - 1) * toothW;
      path.lineTo(xMid, size.height);
      path.lineTo(xLeft, size.height - toothH);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_TicketBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
