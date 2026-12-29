part of 'home_screen.dart';

extension _HomeUpdateBanner on HomeScreenState {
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
}
