part of 'home_screen.dart';

extension _HomeFeedCards on HomeScreenState {
  Widget _emptyFeedCard() {
    final scheme = Theme.of(context).colorScheme;
    return KayuhCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          const KayuhLogo(size: 48),
          const SizedBox(height: 12),
          const Text(
            'Belum ada aktivitas di beranda',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            'Rekam perjalanan pertamamu untuk melihat peta rute dan statistik seperti feed Strava.',
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: widget.onStartRecording,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Mulai Rekam Rute'),
          ),
        ],
      ),
    );
  }

  Widget _stravaFeedCard(
    ActivityModel activity, {
    required bool isBestDistance,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final userName = widget.settings.userName.trim().isNotEmpty
        ? widget.settings.userName.trim()
        : 'Pengendara Kayuh';
    final initial = userName.substring(0, 1).toUpperCase();
    final isLiked = activity.id != null && _likedIds.contains(activity.id);
    final routePts =
        activity.points.map((p) => LatLng(p.lat, p.lng)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => _openActivityDetail(activity),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.signOrange,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                _feedModeIcon(activity.mode),
                                size: 15,
                                color: scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  '${formatDateTime(activity.startTime)} · Sumatera Barat',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  activity.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _feedMetric(
                        'Jarak',
                        formatDistance(activity.distanceMeters),
                      ),
                    ),
                    Expanded(
                      child: _feedMetric(
                        activity.elevationGainMeters >= 1
                            ? 'Kenaikan Elev.'
                            : 'Waktu',
                        activity.elevationGainMeters >= 1
                            ? '${activity.elevationGainMeters.round()} m'
                            : formatDuration(activity.durationSeconds),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Prestasi',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(
                                Icons.workspace_premium,
                                color: Color(0xFFD48800),
                                size: 18,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                isBestDistance ? '3' : '1',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (isBestDistance || activity.elevationGainMeters >= 20) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest
                          .withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5B400)
                                .withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.workspace_premium,
                            color: Color(0xFFD48800),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isBestDistance
                                ? 'Rekor jarak terjauh Anda sepanjang masa!'
                                : 'Pendakian terbesar Anda sepanjang masa!',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _openActivityDetail(activity),
          child: SizedBox(
            height: 235,
            width: double.infinity,
            child: routePts.length > 1
                ? IgnorePointer(
                    child: FlutterMap(
                      options: MapOptions(
                        initialCameraFit: CameraFit.bounds(
                          bounds: LatLngBounds.fromPoints(routePts),
                          padding: const EdgeInsets.all(28),
                        ),
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.none,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.kayuh.kayuh',
                          tileProvider: KayuhOfflineTileProvider.instance,
                        ),
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: routePts,
                              strokeWidth: 4.5,
                              color: AppColors.signOrange,
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                : Container(
                    color: scheme.surfaceContainerHighest,
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.map_outlined,
                          size: 36,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Pratinjau rute tidak tersedia',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              IconButton(
                tooltip: 'Suka',
                onPressed: () {
                  if (activity.id == null) return;
                  _updateState(() {
                    if (isLiked) {
                      _likedIds.remove(activity.id);
                    } else {
                      _likedIds.add(activity.id!);
                    }
                  });
                },
                icon: Icon(
                  isLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
                  color: isLiked
                      ? AppColors.signOrange
                      : scheme.onSurfaceVariant,
                ),
              ),
              IconButton(
                tooltip: 'Lihat Detail',
                onPressed: () => _openActivityDetail(activity),
                icon: Icon(
                  Icons.chat_bubble_outline,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              IconButton(
                tooltip: 'Bagikan',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ShareStudioScreen(
                        activity: activity,
                        settings: widget.settings,
                      ),
                    ),
                  );
                },
                icon: Icon(
                  Icons.share_outlined,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Container(
          height: 8,
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        ),
      ],
    );
  }

  Widget _feedMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  IconData _feedModeIcon(ActivityMode mode) => switch (mode) {
        ActivityMode.sepeda => Icons.directions_bike,
        ActivityMode.lari => Icons.directions_run,
        ActivityMode.jalan => Icons.directions_walk,
        ActivityMode.motor => Icons.two_wheeler,
        ActivityMode.mobil => Icons.directions_car,
      };

  Future<void> _openActivityDetail(ActivityModel activity) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ActivityDetailScreen(
          activity: activity,
          settings: widget.settings,
        ),
      ),
    );
    await reload();
  }
}
