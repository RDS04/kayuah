part of 'home_screen.dart';

extension _HomeUpdateBanner on HomeScreenState {
  Future<void> _showUpdatePopupDialog() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) {
        return ListenableBuilder(
          listenable: AppUpdateService.instance,
          builder: (context, _) {
            final updater = AppUpdateService.instance;
            final update = updater.availableUpdate;
            if (update == null) {
              return const SizedBox.shrink();
            }
            return AlertDialog(
              backgroundColor: AppColors.asphalt,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.signOrange,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.system_update_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Update APK Tersedia',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'v${AppUpdateService.currentVersion} → v${update.version}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    updater.errorMessage ??
                        (updater.downloading
                            ? 'Mengunduh pembaruan (${(updater.downloadProgress * 100).round()}%)…'
                            : update.notes),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                  if (updater.downloading) ...[
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: updater.downloadProgress > 0
                            ? updater.downloadProgress
                            : null,
                        minHeight: 6,
                        color: AppColors.signOrange,
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: updater.downloading
                      ? null
                      : () => Navigator.of(dialogCtx).pop(),
                  child: Text(
                    'Nanti',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: updater.downloading
                      ? null
                      : updater.downloadAndInstallUpdate,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.signOrange,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: Text(
                    updater.downloading ? 'Mengunduh…' : 'Update sekarang',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _updateOfferBanner() {
    return ListenableBuilder(
      listenable: AppUpdateService.instance,
      builder: (context, _) {
        final updater = AppUpdateService.instance;
        final update = updater.availableUpdate;
        if (update == null || updater.dismissedBanner) {
          return const SizedBox.shrink();
        }

        final title = updater.downloading
            ? 'Mengunduh pembaruan'
            : 'Pembaruan tersedia · v${update.version}';
        final description = updater.errorMessage ??
            (updater.downloading
                ? 'Mengunduh APK KAYUAH terbaru (${(updater.downloadProgress * 100).round()}%)…'
                : update.notes);

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
          decoration: BoxDecoration(
            color: AppColors.asphalt,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.asphalt.withValues(alpha: 0.16),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Transform.rotate(
                angle: 0.7853981633974483,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.signOrange,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Transform.rotate(
                    angle: -0.7853981633974483,
                    child: const Icon(
                      Icons.download_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.76),
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: updater.downloading
                            ? (updater.downloadProgress > 0
                                ? updater.downloadProgress
                                : null)
                            : 1.0,
                        minHeight: 5,
                        color: AppColors.signOrange,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton(
                    onPressed: updater.downloading
                        ? null
                        : updater.downloadAndInstallUpdate,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.signOrange,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          AppColors.signOrange.withValues(alpha: 0.55),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 11,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    child: Text(updater.downloading ? 'Mengunduh' : 'Update'),
                  ),
                  TextButton(
                    onPressed:
                        updater.downloading ? null : updater.dismissBanner,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Nanti',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _targetReachedBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.forest.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.forest.withValues(alpha: 0.35)),
      ),
      child: const Row(
        children: [
          Icon(Icons.emoji_events_rounded, color: AppColors.forest, size: 18),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Target kalori hari ini tercapai',
              style: TextStyle(
                color: AppColors.forest,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recordedCaloriesBreakdown(ColorScheme scheme) {
    final byMode = <ActivityMode, double>{};
    for (final a in _activities) {
      if (a.isExample || a.isVehicle || !isSameDay(a.startTime, _selectedDay)) {
        continue;
      }
      final kcal = a.caloriesForWeight(widget.settings.currentWeightKg);
      if (kcal > 0) {
        byMode[a.mode] = (byMode[a.mode] ?? 0) + kcal;
      }
    }
    if (byMode.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final entry in byMode.entries)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.signOrange.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppColors.signOrange.withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                '${entry.key.label} · ${formatNumber(entry.value)} kkal',
                style: const TextStyle(
                  color: AppColors.signOrange,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
