part of 'history_screen.dart';

extension _HistorySections on HistoryScreenState {
  Widget _activityCard(ActivityModel activity) {
    final energy = activity.isVehicle
        ? 'BBM Â±${formatDecimal(activity.fuelLiters, digits: 2)} L'
        : '${formatNumber(activity.caloriesForWeight(widget.settings.currentWeightKg))} kkal';
    return KayuhCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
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
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 76,
                height: 76,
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
                            strokeWidth: 4,
                          ),
                        ),
                      ),
                    Positioned(
                      left: 5,
                      bottom: 5,
                      child: SizedBox(
                        width: 28,
                        height: 35,
                        child: ClipPath(
                          clipper: const DiamondClipper(),
                          child: Container(
                            color: AppColors.signOrange,
                            alignment: Alignment.center,
                            child: ModePictogram(
                              mode: activity.mode,
                              color: Colors.white,
                              size: 21,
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
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${activity.mode.label} Â· ${formatDateTime(activity.startTime)}'
                    '${activity.source == 'esp32' ? ' Â· dari alat ESP32' : ''}',
                    style: TextStyle(
                      color: activity.source == 'esp32'
                          ? AppColors.forest
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: activity.source == 'esp32'
                          ? FontWeight.w800
                          : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${formatDistance(activity.distanceMeters)} Â· '
                    '${formatDuration(activity.durationSeconds)} Â· '
                    '${formatSpeed(activity.avgSpeedKmh)} Â· '
                    'â†‘${activity.elevationGainMeters.toStringAsFixed(0)} m Â· $energy',
                    style: const TextStyle(
                      color: AppColors.signOrange,
                      fontWeight: FontWeight.w800,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Hapus',
              onPressed: () => _delete(activity),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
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
