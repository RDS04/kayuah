part of 'offline_map_screen.dart';

extension _OfflineMapStorage on _OfflineMapScreenState {
  int get _userId => widget.settings?.userId ?? 0;
  String get _apiBaseUrl =>
      widget.settings?.apiBaseUrl ?? 'http://localhost:3000';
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
      }
    }

    if (!mounted) return;
    _updateState(() {
      _storedAreas = areas;
      _loading = false;
    });
  }

  Future<void> _saveStoredAreas([List<_StoredArea>? areas]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode((areas ?? _storedAreas).map((a) => a.toMap()).toList()),
    );
  }

  void _startDownload(_OfflineLocation location) {
    _timers[location.id]?.cancel();
    _updateState(() => _progress[location.id] = 0);
    _timers[location.id] = Timer.periodic(
      const Duration(milliseconds: 120),
      (timer) async {
        if (!mounted) {
          timer.cancel();
          return;
        }
        final next = (_progress[location.id] ?? 0) + 0.045;
        if (next < 1) {
          _updateState(() => _progress[location.id] = next);
          return;
        }
        timer.cancel();
        final now = DateTime.now();
        final area = _StoredArea(
          id: location.id,
          name: location.name,
          detail:
              '25×25 km · ${_detailLevel.zoomLabel} · diperbarui ${formatDate(now)}',
          sizeMb: location.sizeFor(_detailLevel),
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
          unawaited(
            const AuthService().saveOfflineMap(
              baseUrl: _apiBaseUrl,
              userId: _userId,
              areaId: area.id,
              name: area.name,
              detail: area.detail,
              sizeMb: area.sizeMb,
              downloadedAt: area.downloadedAt,
            ),
          );
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Area ${location.name} tersimpan ke akun Anda.',
            ),
          ),
        );
      },
    );
  }

  Future<void> _deleteArea(_StoredArea area) async {
    _timers[area.id]?.cancel();
    _updateState(() {
      _storedAreas =
          _storedAreas.where((stored) => stored.id != area.id).toList();
      _progress.remove(area.id);
    });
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
}
