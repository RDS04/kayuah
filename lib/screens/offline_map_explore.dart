part of 'offline_map_screen.dart';

extension _OfflineMapExplore on _OfflineMapScreenState {
  void _resetSearch() {
    FocusScope.of(context).unfocus();
    _searchDebounce?.cancel();
    _searchSeq++;
    _searchController.clear();
    _updateState(() {
      _query = '';
      _onlineResults = [];
      _searchingOnline = false;
      _selected = null;
      _routePoints = [];
      _routeDistanceMeters = null;
      _routeDurationSeconds = null;
      _routing = false;
    });
    final target = _currentPos ?? _OfflineMapScreenState._padang;
    try {
      _mapController.moveAndRotate(target, 14.5, 0);
    } catch (_) {}
  }

  Widget _buildExploreMap() {
    final route = _routePoints;
    final center = _selected != null
        ? LatLng(_selected!.lat, _selected!.lng)
        : (_currentPos ?? _OfflineMapScreenState._padang);

    return Positioned.fill(
      child: ColoredBox(
        color: _is3dMap ? const Color(0xFF0A1118) : Colors.transparent,
        child: ClipRect(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: _is3dMap ? 1.0 : 0.0),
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
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: 15.0,
                onPositionChanged: (camera, hasGesture) {
                  if ((camera.rotation - _mapRotation).abs() > 0.5) {
                    _updateState(() => _mapRotation = camera.rotation);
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
                TileLayer(
                  urlTemplate: _satelliteMode
                      ? MapboxConfig.satelliteTileUrl
                      : MapboxConfig.streetsTileUrl,
                  userAgentPackageName: 'com.kayuh.kayuh',
                  tileProvider: KayuhOfflineTileProvider.instance,
                ),
                if (route.length > 1)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: route,
                        strokeWidth: 7,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                      Polyline(
                        points: route,
                        strokeWidth: 4.5,
                        color: AppColors.signOrange,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    if (_currentPos != null)
                      Marker(
                        point: _currentPos!,
                        width: 78,
                        height: 78,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Transform.rotate(
                              angle:
                                  (_activeHeading + _mapRotation) * math.pi / 180,
                              child: const SizedBox(
                                width: 78,
                                height: 78,
                                child: CustomPaint(
                                  painter: _PetaDirectionalConePainter(),
                                ),
                              ),
                            ),
                            Transform.scale(
                              scale: 1.0 +
                                  (0.10 *
                                      (0.5 - (_pulsePhase - 0.5).abs()) *
                                      2),
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E6BF1),
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: Colors.white, width: 3),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.28),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_selected != null)
                      Marker(
                        point: LatLng(_selected!.lat, _selected!.lng),
                        width: 38,
                        height: 38,
                        child: const Icon(
                          Icons.location_on,
                          color: AppColors.signOrange,
                          size: 36,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopSearchBar() {
    final scheme = Theme.of(context).colorScheme;
    final selected = _selected;
    final isSaved = selected != null && _isStored(selected.id);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 50,
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  PopupMenuButton<ActivityMode>(
                    tooltip: 'Pilih mode rute',
                    initialValue: _routeMode,
                    onSelected: _changeRouteMode,
                    itemBuilder: (_) => [
                      for (final m in ActivityMode.values)
                        PopupMenuItem(
                          value: m,
                          child: Row(
                            children: [
                              Icon(_modeIcon(m),
                                  color: AppColors.signOrange, size: 20),
                              const SizedBox(width: 10),
                              Text(m.label,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          Icon(_modeIcon(_routeMode),
                              color: AppColors.signOrange, size: 22),
                          const Icon(Icons.keyboard_arrow_down, size: 18),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 24,
                    color: scheme.outlineVariant,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onQueryChanged,
                      textInputAction: TextInputAction.search,
                      textAlignVertical: TextAlignVertical.center,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      onSubmitted: _searchOnline,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: _isOnline
                            ? 'Cari wilayah atau tempat tujuan...'
                            : 'Peta Offline · cari area...',
                        hintStyle: const TextStyle(fontSize: 14),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        suffixIconConstraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        suffixIcon: (_query.isNotEmpty ||
                                _selected != null ||
                                _routePoints.isNotEmpty)
                            ? IconButton(
                                tooltip: 'Reset pencarian',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 36,
                                ),
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: _resetSearch,
                              )
                            : null,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: selected == null
                        ? null
                        : () => _startDownload(selected),
                    icon: Icon(
                      isSaved ? Icons.bookmark : Icons.bookmark_border,
                      size: 19,
                      color: AppColors.asphalt,
                    ),
                    label: Text(
                      isSaved ? 'Tersimpan' : 'Simpan',
                      style: const TextStyle(
                        color: AppColors.asphalt,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterChip(
                    'Rute',
                    active: _activeFilter == 'Rute',
                    onTap: () => _updateState(() => _activeFilter = 'Rute'),
                  ),
                  _filterChip(
                    'Panjang',
                    active: _activeFilter == 'Panjang',
                    onTap: () => _updateState(() => _activeFilter = 'Panjang'),
                  ),
                  _filterChip(
                    'Elevasi',
                    active: _activeFilter == 'Elevasi',
                    onTap: () => _updateState(() => _activeFilter = 'Elevasi'),
                  ),
                  _filterChip(
                    _satelliteMode ? 'Satelit' : 'Permukaan',
                    active: _satelliteMode,
                    onTap: () =>
                        _updateState(() => _satelliteMode = !_satelliteMode),
                  ),
                  if (!_isOnline)
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Chip(
                        visualDensity: VisualDensity.compact,
                        backgroundColor: AppColors.asphalt,
                        label: Text(
                          'Peta Offline',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_query.trim().isNotEmpty) _buildSearchDropdown(),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(
    String label, {
    required bool active,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: scheme.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: active ? AppColors.signOrange : scheme.outlineVariant,
            width: active ? 1.5 : 1,
          ),
        ),
        elevation: 2,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Text(
              label,
              style: TextStyle(
                color: active ? AppColors.signOrange : scheme.onSurface,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchDropdown() {
    final results = _searchResults;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      constraints: const BoxConstraints(maxHeight: 240),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: _searchingOnline && results.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text('Mencari lokasi...'),
                ],
              ),
            )
          : results.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Lokasi tidak ditemukan. Coba kata kunci lain.'),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  itemCount: results.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final loc = results[i];
                    final origin = _currentPos ?? _OfflineMapScreenState._padang;
                    final dist = Geolocator.distanceBetween(
                      origin.latitude,
                      origin.longitude,
                      loc.lat,
                      loc.lng,
                    );
                    return ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.location_on_outlined,
                        color: AppColors.signOrange,
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              loc.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          if (_isStored(loc.id))
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.forest.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text(
                                'Offline',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.forest,
                                ),
                              ),
                            ),
                        ],
                      ),
                      subtitle: Text(
                        loc.region,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Text(
                        formatDistance(dist),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      onTap: () => _pickDestination(loc),
                    );
                  },
                ),
    );
  }

}
