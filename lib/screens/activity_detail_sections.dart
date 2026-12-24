part of 'activity_detail_screen.dart';

extension _ActivityDetailSections on _ActivityDetailScreenState {
  Widget _buildDetailsSection(List<(int, int, double)> splits, String energyLabel, String energyValue) {
    return
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KayuhCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _activity.points.length < 2
                                    ? null
                                    : _toggleReplay,
                                icon: Icon(
                                  _replaying
                                      ? Icons.pause
                                      : Icons.play_arrow,
                                ),
                                label: Text(
                                  _replaying
                                      ? 'Jeda putar ulang'
                                      : 'Putar ulang rute',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton.icon(
                              onPressed: _resetReplay,
                              icon: const Icon(Icons.replay),
                              label: const Text('Ulang'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                          value: _replayController.value,
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(99),
                          backgroundColor:
                              Theme.of(context).colorScheme.outlineVariant,
                          valueColor: const AlwaysStoppedAnimation(
                            AppColors.signOrange,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${_activity.mode.label} Â· ${formatDateTime(_activity.startTime)} Â· ${_activity.sourceLabel}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.05,
                    children: [
                      StatTile(
                        label: 'Jarak',
                        value: formatDistance(_activity.distanceMeters),
                        icon: Icons.route,
                        valueColor: AppColors.signOrange,
                      ),
                      StatTile(
                        label: 'Durasi bergerak',
                        value: formatDuration(_activity.durationSeconds),
                        icon: Icons.timer_outlined,
                      ),
                      StatTile(
                        label: 'Kecepatan rata-rata',
                        value: formatSpeed(_activity.avgSpeedKmh),
                        icon: Icons.speed,
                      ),
                      StatTile(
                        label: 'Kecepatan maks',
                        value: formatSpeed(_activity.maxSpeedKmh),
                        icon: Icons.bolt_outlined,
                      ),
                      StatTile(
                        label: energyLabel,
                        value: energyValue,
                        icon: _activity.isVehicle
                            ? Icons.local_gas_station_outlined
                            : Icons.local_fire_department_outlined,
                      ),
                      StatTile(
                        label: 'Pace',
                        value: formatPace(_activity.paceSecondsPerKm),
                        icon: Icons.directions_run_outlined,
                      ),
                      StatTile(
                        label: 'Kenaikan elevasi',
                        value:
                            '${_activity.elevationGainMeters.toStringAsFixed(0)} m',
                        icon: Icons.terrain_outlined,
                      ),
                      StatTile(
                        label: 'Waktu berhenti',
                        value: formatDuration(_activity.stoppedSeconds),
                        icon: Icons.pause_circle_outline,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const SectionTitle(
                    title: 'Foto aktivitas',
                    subtitle:
                        'Foto ini ikut tampil di Detail dan template Bagikan.',
                  ),
                  const SizedBox(height: 10),
                  KayuhCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                          child: SizedBox(
                            height: 220,
                            width: double.infinity,
                            child: _photoWidget(),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: _pickPhoto,
                                icon: const Icon(Icons.photo_library_outlined),
                                label: const Text('Pilih foto dari HP'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _savePhotoPath('sample'),
                                icon: const Icon(Icons.image_outlined),
                                label: const Text('Foto contoh'),
                              ),
                              if (_activity.hasPhoto)
                                TextButton.icon(
                                  onPressed: () => _savePhotoPath(null),
                                  icon: const Icon(Icons.delete_outline),
                                  label: const Text('Hapus foto'),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ShareStudioScreen(
                              activity: _activity,
                              settings: widget.settings,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.share_outlined),
                      label: const Text('Bagikan aktivitas'),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const SectionTitle(title: 'Profil elevasi'),
                  const SizedBox(height: 10),
                  KayuhCard(
                    child: SizedBox(
                      height: 140,
                      width: double.infinity,
                      child: _activity.points.length < 2
                          ? const Center(
                              child: Text('Data elevasi tidak cukup.'),
                            )
                          : CustomPaint(
                              painter: _ElevationPainter(
                                _activity.points
                                    .map((p) => p.elevation)
                                    .toList(),
                                AppColors.signOrange,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const SectionTitle(title: 'Split per kilometer'),
                  const SizedBox(height: 8),
                  if (splits.isEmpty)
                    const KayuhCard(
                      child: Text('Belum ada split penuh 1 km.'),
                    ),
                  ...splits.map(
                    (split) => KayuhCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 16,
                          backgroundColor:
                              AppColors.signOrange.withValues(alpha: 0.14),
                          child: Text(
                            '${split.$1}',
                            style: const TextStyle(
                              color: AppColors.signOrange,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        title: Text('Km ${split.$1}'),
                        subtitle: Text(formatSpeed(split.$3)),
                        trailing: Text(
                          formatDuration(split.$2),
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
  }
}
