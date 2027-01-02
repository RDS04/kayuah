part of 'device_profile_screen.dart';

extension _DeviceProfileSettings on DeviceProfileScreenState {
  Widget _settingsPanel(AppSettings settings) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _settingsGroupLabel('PEREKAMAN & TARGET'),
        _settingsCard(
          scheme: scheme,
          children: [
            _settingsTile(
              icon: Icons.monitor_weight_outlined,
              accent: AppColors.signOrange,
              title: 'Target & Berat Badan',
              subtitle:
                  '${formatNumber(settings.dailyCalorieTarget)} kkal/hari · '
                  '${formatDecimal(settings.currentWeightKg)} kg → '
                  '${formatDecimal(settings.targetWeightKg)} kg',
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
              ),
              onTap: _openTargetSettings,
            ),
            _settingsDivider(scheme),
            _settingsSwitchTile(
              icon: Icons.traffic_outlined,
              accent: AppColors.forest,
              title: 'Auto-pause',
              subtitle: 'Berhenti di lampu merah, waktu dan jarak ikut jeda.',
              value: settings.autoPauseEnabled,
              onChanged: (value) {
                widget.onSettingsChanged(
                  settings.copyWith(autoPauseEnabled: value),
                );
              },
            ),
            _settingsDivider(scheme),
            _settingsSwitchTile(
              icon: Icons.volume_up_outlined,
              accent: AppColors.river,
              title: 'Suara pemandu',
              subtitle: 'Pengumuman setiap ${settings.voiceIntervalMeters} m',
              value: settings.voiceEnabled,
              onChanged: (value) {
                widget.onSettingsChanged(
                  settings.copyWith(voiceEnabled: value),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: dark
                      ? Colors.white.withValues(alpha: 0.04)
                      : AppColors.pagi,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                child: Row(
                  children: [
                    for (final option in const [
                      (500, '500 m'),
                      (1000, '1 km'),
                      (2000, '2 km'),
                    ])
                      Expanded(
                        child: _voiceIntervalChip(
                          label: option.$2,
                          selected: settings.voiceIntervalMeters == option.$1,
                          onTap: () {
                            widget.onSettingsChanged(
                              settings.copyWith(
                                voiceEnabled: true,
                                voiceIntervalMeters: option.$1,
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(width: 6),
                    Material(
                      color: AppColors.river.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: _voice.test,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.play_arrow_rounded,
                                size: 17,
                                color: AppColors.river,
                              ),
                              SizedBox(width: 3),
                              Text(
                                'Tes',
                                style: TextStyle(
                                  color: AppColors.river,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _settingsGroupLabel('KESELAMATAN & TAMPILAN'),
        _settingsCard(
          scheme: scheme,
          children: [
            _settingsTile(
              icon: Icons.shield_outlined,
              accent: settings.liveActive ? AppColors.forest : AppColors.river,
              title: 'Live tracking keselamatan',
              subtitle: settings.liveActive
                  ? 'Aktif untuk ${settings.liveRecipient} · ${settings.liveCode}'
                  : 'Bagikan posisi ke keluarga saat bergerak.',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (settings.liveActive)
                    Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.forest.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'AKTIF',
                        style: TextStyle(color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.8),
                      ),
                    ),
                  Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
                ],
              ),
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
            _settingsDivider(scheme),
            _settingsSwitchTile(
              icon: widget.isSenja
                  ? Icons.nightlight_outlined
                  : Icons.wb_sunny_outlined,
              accent: AppColors.signOrange,
              title: 'Mode senja',
              subtitle: 'Tema redup lembut, nyaman dipakai malam hari.',
              value: widget.isSenja,
              onChanged: widget.onThemeChanged,
            ),
          ],
        ),
        const SizedBox(height: 18),
        _settingsGroupLabel('SISTEM & APLIKASI'),
        _settingsCard(
          scheme: scheme,
          children: [
            _settingsTile(
              icon: Icons.offline_bolt_outlined,
              accent: AppColors.forest,
              title: 'Offline-first',
              subtitle:
                  'Rekam rute, riwayat, rekor, dan statistik tetap jalan tanpa '
                  'internet. Cuaca dan live tracking butuh internet.',
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.forest.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'SIAP',
                  style: TextStyle(color: AppColors.forest, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.7),
                ),
              ),
            ),
            _settingsDivider(scheme),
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
                    _settingsTile(
                      icon: update != null
                          ? Icons.system_update_rounded
                          : Icons.system_update_alt_outlined,
                      accent: update != null
                          ? AppColors.signOrange
                          : AppColors.river,
                      title: 'Cek Update Software',
                      subtitle: subtitle,
                      trailing: updater.checking
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : update != null
                              ? FilledButton(
                                  onPressed: updater.downloading ? null : updater.downloadAndInstallUpdate,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.signOrange,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                  child: const Text('Update'),
                                )
                              : Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
                      onTap: updater.checking || updater.downloading
                          ? null
                          : () => updater.checkForUpdate(),
                    ),
                    if (updater.downloading)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: updater.downloadProgress > 0
                                ? updater.downloadProgress
                                : null,
                            minHeight: 5,
                            color: AppColors.signOrange,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            _settingsDivider(scheme),
            _settingsTile(
              icon: Icons.explore_outlined,
              accent: AppColors.river,
              title: 'Putar Ulang Tur Fitur',
              subtitle: 'Tampilkan kembali penunjuk fungsi menu aplikasi.',
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
              ),
              onTap: () {
                widget.onSettingsChanged(
                  settings.copyWith(hasSeenGuide: false),
                );
              },
            ),
            _settingsDivider(scheme),
            _settingsTile(
              icon: Icons.info_outline_rounded,
              accent: scheme.onSurfaceVariant,
              title: 'Tentang Kayuah',
              subtitle:
                  'Versi ${AppUpdateService.currentVersion} · Dart / Flutter · Padang',
            ),
          ],
        ),
        const SizedBox(height: 18),
        _settingsGroupLabel('AKUN'),
        _settingsCard(
          scheme: scheme,
          borderColor: scheme.error.withValues(alpha: 0.28),
          children: [
            _settingsTile(
              icon: Icons.open_in_browser_rounded,
              accent: AppColors.signOrange,
              title: 'Buka Web KAYUAH',
              subtitle: 'Masuk otomatis ke dashboard web dengan akun ini',
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
              ),
              onTap: () async {
                final ok = await const AuthService().openWebDashboard(
                  apiBaseUrl: settings.apiBaseUrl,
                  userId: settings.userId,
                );
                if (!mounted) return;
                if (!ok) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Membuka halaman login web (server SSO sedang offline).',
                      ),
                    ),
                  );
                }
              },
            ),
            _settingsDivider(scheme),
            _settingsTile(
              icon: Icons.logout_rounded,
              accent: scheme.error,
              title: 'Keluar Akun',
              titleColor: scheme.error,
              subtitle: 'Kembali ke halaman Masuk / Daftar',
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: scheme.error.withValues(alpha: 0.8),
              ),
              onTap: () {
                const AuthService().logout(baseUrl: settings.apiBaseUrl);
                SocialService.instance.reset();
                DatabaseHelper.instance.activeUserId = 0;
                widget.onSettingsChanged(
                  settings.copyWith(
                    userId: 0,
                    userName: '',
                    userEmail: '',
                    isLoggedIn: false,
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _settingsGroupLabel(String label) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        label,
        style: TextStyle(
          color: scheme.onSurfaceVariant,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.3,
        ),
      ),
    );
  }

  Widget _settingsCard({
    required ColorScheme scheme,
    required List<Widget> children,
    Color? borderColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor ?? scheme.outlineVariant.withValues(alpha: 0.85),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }

  Widget _settingsDivider(ColorScheme scheme) => Divider(
        height: 1,
        thickness: 1,
        indent: 68,
        color: scheme.outlineVariant.withValues(alpha: 0.5),
      );

  Widget _settingsIconBadge(IconData icon, Color accent) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, size: 20, color: accent),
    );
  }

  Widget _settingsTile({
    required IconData icon,
    required Color accent,
    required String title,
    required String subtitle,
    Color? titleColor,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            _settingsIconBadge(icon, accent),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: titleColor ?? scheme.onSurface,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 10),
              trailing,
            ],
          ],
        ),
      ),
    );
  }

  Widget _settingsSwitchTile({
    required IconData icon,
    required Color accent,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return _settingsTile(
      icon: icon,
      accent: accent,
      title: title,
      subtitle: subtitle,
      onTap: () => onChanged(!value),
      trailing: Switch.adaptive(
        value: value,
        onChanged: onChanged,
        activeTrackColor: AppColors.signOrange,
      ),
    );
  }

  Widget _voiceIntervalChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? AppColors.forest : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (selected) ...[
                const Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: Colors.white,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : scheme.onSurface,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
