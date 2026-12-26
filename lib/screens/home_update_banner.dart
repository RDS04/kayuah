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
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF141916),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.signOrange.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.system_update_rounded,
                    color: AppColors.signOrangeSoft,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Update Tersedia · v${update.version}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: updater.downloading
                        ? null
                        : updater.dismissBanner,
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white60,
                      size: 18,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                update.notes,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 12.5,
                ),
              ),
              if (updater.downloading) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: updater.downloadProgress > 0
                      ? updater.downloadProgress
                      : null,
                  color: AppColors.signOrange,
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                ),
                const SizedBox(height: 4),
                Text(
                  'Mengunduh pembaruan ${(updater.downloadProgress * 100).round()}%…',
                  style: const TextStyle(
                    color: AppColors.signOrangeSoft,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ] else ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    FilledButton(
                      onPressed: updater.downloadAndInstallUpdate,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.signOrange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                      child: const Text('Update Sekarang'),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: updater.dismissBanner,
                      child: const Text(
                        'Nanti',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
