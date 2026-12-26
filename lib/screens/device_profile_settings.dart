part of 'device_profile_screen.dart';

extension _DeviceProfileSettings on DeviceProfileScreenState {
  Widget _settingsPanel(AppSettings settings) {
    final scheme = Theme.of(context).colorScheme;
    Widget divider() => Divider(
          height: 1,
          indent: 56,
          color: scheme.outlineVariant,
        );
    return _panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.monitor_weight_outlined),
            title: const Text('Target & Berat Badan'),
            subtitle: Text(
              '${formatNumber(settings.dailyCalorieTarget)} kkal/hari · '
              '${formatDecimal(settings.currentWeightKg)} kg → '
              '${formatDecimal(settings.targetWeightKg)} kg',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openTargetSettings,
          ),
          divider(),
          SwitchListTile(
            secondary: const Icon(Icons.traffic_outlined),
            title: const Text('Auto-pause'),
            subtitle: const Text(
              'Berhenti di lampu merah, waktu dan jarak ikut berhenti.',
            ),
            value: settings.autoPauseEnabled,
            onChanged: (value) {
              widget.onSettingsChanged(
                settings.copyWith(autoPauseEnabled: value),
              );
            },
          ),
          divider(),
          SwitchListTile(
            secondary: const Icon(Icons.volume_up_outlined),
            title: const Text('Suara pemandu'),
            subtitle: Text(
              'Pengumuman setiap ${settings.voiceIntervalMeters} m',
            ),
            value: settings.voiceEnabled,
            onChanged: (value) {
              widget.onSettingsChanged(
                settings.copyWith(voiceEnabled: value),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 500, label: Text('500 m')),
                      ButtonSegment(value: 1000, label: Text('1 km')),
                      ButtonSegment(value: 2000, label: Text('2 km')),
                    ],
                    selected: {settings.voiceIntervalMeters},
                    onSelectionChanged: (value) {
                      widget.onSettingsChanged(
                        settings.copyWith(
                          voiceEnabled: true,
                          voiceIntervalMeters: value.first,
                        ),
                      );
                    },
                  ),
                ),
                IconButton(
                  tooltip: 'Tes suara',
                  onPressed: _voice.test,
                  icon: const Icon(Icons.play_circle_outline),
                ),
              ],
            ),
          ),
          divider(),
          ListTile(
            leading: const Icon(Icons.shield_outlined),
            title: const Text('Live tracking keselamatan'),
            subtitle: Text(
              settings.liveActive
                  ? 'Aktif untuk ${settings.liveRecipient} · '
                      '${settings.liveCode}'
                  : 'Bagikan posisi ke keluarga saat bergerak.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LiveTrackingScreen(
                    settings: widget.settings,
                    onSettingsChanged: widget.onSettingsChanged,
                  ),
                ),
              );
            },
          ),
          divider(),
          SwitchListTile(
            secondary: Icon(
              widget.isSenja
                  ? Icons.nightlight_outlined
                  : Icons.wb_sunny_outlined,
            ),
            title: const Text('Mode senja'),
            subtitle: const Text('Tema redup lembut, tidak gelap pekat.'),
            value: widget.isSenja,
            onChanged: widget.onThemeChanged,
          ),
          divider(),
          const ListTile(
            leading: Icon(Icons.offline_bolt_outlined),
            title: Text('Offline-first'),
            subtitle: Text(
              'Rekam rute, riwayat, rekor, dan statistik tetap jalan '
              'tanpa internet. Cuaca dan live tracking butuh internet.',
            ),
          ),
          divider(),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Tentang Kayuh'),
            subtitle: Text('Versi 1.1.0 · Dart / Flutter · Padang'),
          ),
          divider(),
          ListTile(
            leading: const Icon(Icons.explore_outlined),
            title: const Text('Putar Ulang Tur Fitur'),
            subtitle: const Text(
              'Tampilkan kembali penunjuk fungsi menu aplikasi.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              widget.onSettingsChanged(
                settings.copyWith(hasSeenGuide: false),
              );
            },
          ),
          divider(),
          ListTile(
            leading: Icon(Icons.logout, color: scheme.error),
            title: Text(
              'Keluar Akun',
              style: TextStyle(
                color: scheme.error,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: const Text('Kembali ke halaman Masuk / Daftar'),
            onTap: () {
              widget.onSettingsChanged(
                settings.copyWith(isLoggedIn: false),
              );
            },
          ),
          divider(),
          ListenableBuilder(
            listenable: AppUpdateService.instance,
            builder: (context, _) {
              final updater = AppUpdateService.instance;
              final update = updater.availableUpdate;
              final subtitle = updater.downloading
                  ? 'Mengunduh v${update?.version ?? ''} (${(updater.downloadProgress * 100).round()}%)…'
                  : updater.errorMessage ??
                      updater.statusMessage ??
                      'Versi saat ini ${AppUpdateService.currentVersion} · ketuk untuk cek';
              return Column(
                children: [
                  ListTile(
                    leading: Icon(
                      update != null
                          ? Icons.system_update_rounded
                          : Icons.system_update_alt_outlined,
                      color: update != null ? AppColors.signOrange : null,
                    ),
                    title: const Text('Cek Update Software'),
                    subtitle: Text(subtitle),
                    trailing: updater.checking
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : update != null
                            ? FilledButton(
                                onPressed: updater.downloading
                                    ? null
                                    : updater.downloadAndInstallUpdate,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.signOrange,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                ),
                                child: const Text('Update'),
                              )
                            : const Icon(Icons.chevron_right),
                    onTap: updater.checking || updater.downloading
                        ? null
                        : () => updater.checkForUpdate(),
                  ),
                  if (updater.downloading)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: LinearProgressIndicator(
                        value: updater.downloadProgress > 0
                            ? updater.downloadProgress
                            : null,
                        color: AppColors.signOrange,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
