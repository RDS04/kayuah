part of 'history_screen.dart';

extension _HistorySections on HistoryScreenState {
  Future<bool> _confirmDelete(ActivityModel activity) async {
    final scheme = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        icon: Icon(
          Icons.delete_outline_rounded,
          color: scheme.error,
          size: 32,
        ),
        title: const Text(
          'Hapus riwayat aktivitas?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          '"${activity.title}" (${formatDistance(activity.distanceMeters)}) '
          'akan dihapus permanen dari riwayat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Widget _activityCard(ActivityModel activity) {
    final scheme = Theme.of(context).colorScheme;
    final energy = activity.isVehicle
        ? 'BBM ±${formatDecimal(activity.fuelLiters, digits: 2)} L'
        : '${formatNumber(activity.caloriesForWeight(widget.settings.currentWeightKg))} kkal';

    return KayuhCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ActivityDetailScreen(
                activity: activity,
                settings: widget.settings,
              ),
            ),
          );
          await reload();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 68,
                    height: 68,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (activity.hasSamplePhoto)
                          const SamplePhotoArtwork()
                        else if (activity.hasPhoto)
                          Image.file(
                            File(activity.photoPath!),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const SamplePhotoArtwork(),
                          )
                        else
                          Container(
                            color: AppColors.forest.withValues(alpha: 0.10),
                            child: CustomPaint(
                              painter: RoutePainter(
                                points: activity.points,
                                color: AppColors.signOrange,
                                strokeWidth: 3.5,
                              ),
                            ),
                          ),
                        Positioned(
                          left: 4,
                          bottom: 4,
                          child: SizedBox(
                            width: 24,
                            height: 30,
                            child: ClipPath(
                              clipper: const DiamondClipper(),
                              child: Container(
                                color: AppColors.signOrange,
                                alignment: Alignment.center,
                                child: ModePictogram(
                                  mode: activity.mode,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${activity.mode.label} · ${formatDateTime(activity.startTime)}'
                        '${activity.source == 'esp32' ? ' · ESP32' : ''}',
                        style: TextStyle(
                          color: activity.source == 'esp32'
                              ? AppColors.forest
                              : scheme.onSurfaceVariant,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _historyBadge(
                            '↑ ${activity.elevationGainMeters.toStringAsFixed(0)} m',
                            scheme,
                          ),
                          _historyBadge(energy, scheme),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus',
                  onPressed: () => _delete(activity),
                  icon: Icon(
                    Icons.delete_outline,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.55),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _historyMetric(
                  'Jarak',
                  formatDistance(activity.distanceMeters),
                  accent: true,
                  scheme: scheme,
                ),
                _historyMetric(
                  'Waktu',
                  formatDuration(activity.durationSeconds),
                  scheme: scheme,
                ),
                _historyMetric(
                  'Rata-rata',
                  formatSpeed(activity.avgSpeedKmh),
                  scheme: scheme,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _historyBadge(String text, ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _historyMetric(
    String label,
    String value, {
    bool accent = false,
    required ColorScheme scheme,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: accent ? AppColors.signOrange : scheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dashWidth = 7.0;
        const gap = 5.0;
        final count = (constraints.maxWidth / (dashWidth + gap)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(
              width: dashWidth,
              height: 1.6,
              color: AppColors.forest.withValues(alpha: 0.55),
            ),
          ),
        );
      },
    );
  }
}
