part of 'offline_map_screen.dart';

extension _OfflineMapStorage on _OfflineMapScreenState {
  int get _userId => widget.settings?.userId ?? 0;
  String get _apiBaseUrl =>
      widget.settings?.apiBaseUrl ?? 'https://kayuah.paradiseofmath.com';
  String get _storageKey => 'offlineStoredAreasV2_user_$_userId';

  Future<void> _loadStoredAreas() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    List<_StoredArea> areas;
    if (raw == null) {
      areas = [];
    } else {
      final decoded = jsonDecode(raw) as List;
      areas = decoded
          .map((e) => _StoredArea.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    }

    if (_userId > 0) {
      final remote = await const AuthService().fetchOfflineMaps(
        baseUrl: _apiBaseUrl,
        userId: _userId,
      );
      if (remote.isNotEmpty) {
        final merged = <_StoredArea>[
          for (final m in remote)
            _StoredArea(
              id: (m['area_id'] as String?) ?? '',
              name: (m['name'] as String?) ?? 'Area Peta',
              detail: (m['detail'] as String?) ?? '',
              sizeMb: (m['size_mb'] as num?)?.toDouble() ?? 28,
              downloadedAt:
                  DateTime.tryParse('${m['downloaded_at'] ?? ''}') ??
                      DateTime.now(),
            ),
        ];
        final remoteIds = merged.map((e) => e.id).toSet();
        for (final local in areas) {
          if (!remoteIds.contains(local.id)) merged.add(local);
        }
        areas = merged;
        await _saveStoredAreas(areas);
        unawaited(_syncMissingTilesForAreas(areas));
      }
    }

    if (!mounted) return;
    _updateState(() {
      _storedAreas = areas;
      _loading = false;
    });
  }

  List<int> _zoomsForDetail(_DetailLevel level) => switch (level) {
        _DetailLevel.hemat => const [13, 14],
        _DetailLevel.standar => const [13, 14, 15],
        _DetailLevel.detail => const [13, 14, 15, 16],
      };

  Future<void> _syncMissingTilesForAreas(List<_StoredArea> areas) async {
    for (final area in areas) {
      final hasLocal = await DatabaseHelper.instance.hasTilesForArea(area.id);
      if (hasLocal) continue;
      final loc = _offlineCatalog.cast<_OfflineLocation?>().firstWhere(
            (e) => e?.id == area.id,
            orElse: () => null,
          );
      if (loc == null) continue;
      final tiles = KayuhOfflineTileProvider.tilesForArea(
        lat: loc.lat,
        lng: loc.lng,
        zooms: const [13, 14],
      );
      for (final t in tiles) {
        try {
          await KayuhOfflineTileProvider.downloadAndStoreTile(
            z: t.z,
            x: t.x,
            y: t.y,
            areaId: area.id,
          );
        } catch (_) {}
      }
    }
  }

  Future<void> _saveStoredAreas([List<_StoredArea>? areas]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode((areas ?? _storedAreas).map((a) => a.toMap()).toList()),
    );
  }

  Future<void> _startDownload(_OfflineLocation location) async {
    _timers[location.id]?.cancel();
    _updateState(() => _progress[location.id] = 0.02);

    final zooms = _zoomsForDetail(_detailLevel);
    final tiles = KayuhOfflineTileProvider.tilesForArea(
      lat: location.lat,
      lng: location.lng,
      zooms: zooms,
    );

    var done = 0;
    var totalBytes = 0;
    const batchSize = 6;
    for (var i = 0; i < tiles.length; i += batchSize) {
      if (!mounted || !_progress.containsKey(location.id)) return;
      final end = math.min(i + batchSize, tiles.length);
      final batch = tiles.sublist(i, end);
      final sizes = await Future.wait(
        batch.map((t) async {
          try {
            return await KayuhOfflineTileProvider.downloadAndStoreTile(
              z: t.z,
              x: t.x,
              y: t.y,
              areaId: location.id,
            );
          } catch (_) {
            return 0;
          }
        }),
      );
      for (final s in sizes) {
        totalBytes += s;
      }
      done += batch.length;
      if (!mounted || !_progress.containsKey(location.id)) return;
      _updateState(() => _progress[location.id] = done / tiles.length);
    }

    if (!mounted) return;
    final now = DateTime.now();
    final actualMb = totalBytes > 0
        ? double.parse((totalBytes / (1024 * 1024)).toStringAsFixed(2))
        : location.sizeFor(_detailLevel);
    final area = _StoredArea(
      id: location.id,
      name: location.name,
      detail:
          '${tiles.length} tile (${_detailLevel.zoomLabel}) · diperbarui ${formatDate(now)}',
      sizeMb: actualMb > 0 ? actualMb : 0.1,
      downloadedAt: now,
    );
    _updateState(() {
      _progress.remove(location.id);
      _storedAreas = [
        area,
        ..._storedAreas.where((stored) => stored.id != location.id),
      ];
    });
    await _saveStoredAreas();
    if (_userId > 0) {
      await const AuthService().saveOfflineMap(
        baseUrl: _apiBaseUrl,
        userId: _userId,
        areaId: area.id,
        name: area.name,
        detail: area.detail,
        sizeMb: area.sizeMb,
        downloadedAt: area.downloadedAt,
      );
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Area ${location.name} tersimpan ke database & siap offline.',
        ),
      ),
    );
  }

  Future<void> _deleteArea(_StoredArea area) async {
    _timers[area.id]?.cancel();
    _updateState(() {
      _storedAreas =
          _storedAreas.where((stored) => stored.id != area.id).toList();
      _progress.remove(area.id);
    });
    await DatabaseHelper.instance.deleteMapTilesForArea(area.id);
    await _saveStoredAreas();
    if (_userId > 0) {
      unawaited(
        const AuthService().deleteOfflineMap(
          baseUrl: _apiBaseUrl,
          userId: _userId,
          areaId: area.id,
        ),
      );
    }
  }

  Future<void> _initLiveLocationAndCompass() async {
    _compassSub = CompassService.headingStream.listen((heading) {
      _compassHeading = heading;
    });
    _ticker = createTicker(_onMapTick)..start();
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }
      final last = await Geolocator.getLastKnownPosition();
      if (last != null && mounted) {
        final pos = LatLng(last.latitude, last.longitude);
        _updateState(() {
          _currentPos = pos;
          if (last.heading >= 0) _gpsHeading = last.heading;
        });
        if (_followPosition && _selected == null) {
          try {
            _mapController.move(pos, _mapController.camera.zoom);
          } catch (_) {}
        }
      }
      if (_currentPos == null) {
        try {
          final current = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 8),
            ),
          );
          if (mounted) {
            final pos = LatLng(current.latitude, current.longitude);
            _updateState(() {
              _currentPos = pos;
              if (current.heading >= 0) _gpsHeading = current.heading;
            });
            if (_followPosition && _selected == null) {
              try {
                _mapController.move(pos, _mapController.camera.zoom);
              } catch (_) {}
            }
          }
        } catch (_) {}
      }
      final LocationSettings settings =
          (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
              ? AndroidSettings(
                  accuracy: LocationAccuracy.bestForNavigation,
                  distanceFilter: 0,
                  intervalDuration: const Duration(seconds: 2),
                  forceLocationManager: !_isOnline,
                )
              : const LocationSettings(
                  accuracy: LocationAccuracy.high,
                  distanceFilter: 0,
                );
      _posSub = Geolocator.getPositionStream(
        locationSettings: settings,
      ).listen((pos) {
        if (!mounted) return;
        _updateState(() {
          _currentPos = LatLng(pos.latitude, pos.longitude);
          _gpsSpeedKmh = pos.speed < 0 ? 0 : pos.speed * 3.6;
          if (pos.heading >= 0) _gpsHeading = pos.heading;
        });
      });
    } catch (_) {}
  }

  void _onMapTick(Duration elapsed) {
    if (!mounted) return;
    final dt = _lastTick == Duration.zero
        ? 0.016
        : ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    var dirty = false;
    final nextPulse = (_pulsePhase + dt * 0.85) % 1.0;
    if ((nextPulse - _pulsePhase).abs() > 0.02) {
      _pulsePhase = nextPulse;
      dirty = true;
    }

    if (_compassFollow) {
      final targetRot = -_activeHeading;
      final diff = ((targetRot - _smoothRotation + 540.0) % 360.0) - 180.0;
      if (diff.abs() > 0.12) {
        _smoothRotation += diff * (1.0 - math.exp(-11.0 * dt));
        _mapRotation = _smoothRotation;
        dirty = true;
        try {
          if (_followPosition && _currentPos != null && _selected == null) {
            _mapController.moveAndRotate(
              _currentPos!,
              _mapController.camera.zoom,
              _smoothRotation,
            );
          } else {
            _mapController.rotate(_smoothRotation);
          }
        } catch (_) {}
      }
    }

    if (dirty) _updateState(() {});
  }

  Widget _buildRightControls() {
    final scheme = Theme.of(context).colorScheme;
    Widget btn({
      required IconData? icon,
      String? text,
      bool active = false,
      required String tooltip,
      required VoidCallback onTap,
    }) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Tooltip(
            message: tooltip,
            child: Material(
              color: scheme.surface,
              shape: CircleBorder(
                side: BorderSide(
                  color: active ? AppColors.signOrange : scheme.outlineVariant,
                  width: active ? 1.6 : 1,
                ),
              ),
              elevation: 4,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: text != null
                        ? Text(
                            text,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              color: active
                                  ? AppColors.signOrange
                                  : scheme.onSurface,
                            ),
                          )
                        : Icon(
                            icon,
                            size: 21,
                            color: active
                                ? AppColors.signOrange
                                : scheme.onSurface,
                          ),
                  ),
                ),
              ),
            ),
          ),
        );

    return Positioned(
      right: 12,
      bottom: _selected != null ? 240 : 120,
      child: Column(
        children: [
          btn(
            icon: _compassFollow ? Icons.explore : Icons.explore_outlined,
            active: _compassFollow,
            tooltip: _compassFollow
                ? 'Kompas aktif (ketuk untuk kunci utara)'
                : 'Aktifkan kompas',
            onTap: _toggleCompassFollow,
          ),
          btn(
            icon: _satelliteMode ? Icons.map_outlined : Icons.layers_outlined,
            active: _satelliteMode,
            tooltip: _satelliteMode ? 'Peta jalan' : 'Peta satelit',
            onTap: () => _updateState(() => _satelliteMode = !_satelliteMode),
          ),
          btn(
            icon: null,
            text: '3D',
            active: _is3dMap,
            tooltip: 'Tampilan 3D',
            onTap: () => _updateState(() => _is3dMap = !_is3dMap),
          ),
          btn(
            icon: Icons.my_location,
            active: _followPosition,
            tooltip: 'Pusatkan ke lokasi saya',
            onTap: _centerOnCurrentPos,
          ),
        ],
      ),
    );
  }

  Future<List<_OfflineLocation>> _searchMapbox(
    String query,
    LatLng origin,
  ) async {
    try {
      final uri = Uri.parse(
        MapboxConfig.geocodingUrl(query, origin.latitude, origin.longitude),
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 7));
      if (response.statusCode != 200) return const [];
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final features = decoded['features'] as List? ?? const [];
      final out = <_OfflineLocation>[];
      for (final raw in features) {
        final f = Map<String, dynamic>.from(raw as Map);
        final center = f['center'] as List?;
        if (center == null || center.length < 2) continue;
        final lng = (center[0] as num).toDouble();
        final lat = (center[1] as num).toDouble();
        final name = (f['text'] as String?)?.trim() ?? query;
        final placeName = (f['place_name'] as String?)?.trim() ?? '';
        final region = placeName.startsWith('$name,')
            ? placeName.substring(name.length + 1).trim()
            : (placeName.isNotEmpty ? placeName : 'Mapbox');
        out.add(
          _OfflineLocation(
            id: 'mb_${f['id'] ?? '${lat}_$lng'}',
            name: name,
            region: region,
            lat: lat,
            lng: lng,
            baseSizeMb: 28,
          ),
        );
      }
      return out;
    } catch (_) {
      return const [];
    }
  }
}

class _PetaDirectionalConePainter extends CustomPainter {
  const _PetaDirectionalConePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final cone = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(center.dx - 15, 4)
      ..quadraticBezierTo(center.dx, -2, center.dx + 15, 4)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            const Color(0xFF1E6BF1).withValues(alpha: 0.45),
            const Color(0xFF1E6BF1).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height / 2)),
    );
  }

  @override
  bool shouldRepaint(_PetaDirectionalConePainter oldDelegate) => false;
}
