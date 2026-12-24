part of 'record_screen.dart';

extension _RecordControlsSheet on _RecordScreenState {
  Widget _buildControlsSheet(RecordingController c) {
    return
                      NotificationListener<DraggableScrollableNotification>(
                      onNotification: (notification) {
                        if ((notification.extent - _sheetExtent).abs() >
                            0.005) {
                          _updateState(() => _sheetExtent = notification.extent);
                        }
                        return false;
                      },
                      child: DraggableScrollableSheet(
                        controller: _sheetController,
                        initialChildSize: 0.32,
                        minChildSize: 0.16,
                        maxChildSize: 0.85,
                        snap: true,
                        snapSizes: const [0.16, 0.32, 0.58, 0.85],
                        builder: (context, scrollController) {
                          return Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(16),
                              ),
                              border: Border(
                                top: BorderSide(
                                  color: Theme.of(context).colorScheme.outline,
                                  width: 1.6,
                                ),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.14),
                                  blurRadius: 6,
                                  offset: const Offset(0, -3),
                                ),
                              ],
                            ),
                            child: CustomScrollView(
                              controller: scrollController,
                              slivers: [
                                SliverToBoxAdapter(
                                  child: GestureDetector(
                                    onTap: _toggleSheet,
                                    behavior: HitTestBehavior.opaque,
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        10,
                                        16,
                                        8,
                                      ),
                                      child: Column(
                                        children: [
                                          Container(
                                            width: 44,
                                            height: 5,
                                            decoration: BoxDecoration(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant
                                                  .withValues(alpha: 0.35),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                _sheetExtent < 0.30
                                                    ? Icons.keyboard_arrow_up
                                                    : Icons.keyboard_arrow_down,
                                                size: 16,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                _sheetExtent < 0.30
                                                    ? 'Tarik ke atas untuk menu & statistik'
                                                    : 'Tarik ke bawah untuk perbesar peta',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                SliverPadding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 4, 16, 24),
                                  sliver: SliverList.list(
                                    children: [
                        if (c.errorMessage != null) ...[
                          MaterialBanner(
                            content: Text(c.errorMessage!),
                            actions: [
                              TextButton(
                                onPressed: () {
                                  _updateState(() => c.errorMessage = null);
                                },
                                child: const Text('Tutup'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                        ModePicker(
                          selected: c.mode,
                          compact: true,
                          onChanged: c.isActive
                              ? null
                              : (mode) {
                                  c.setMode(mode);
                                  widget.onModeChanged(mode);
                                  _controller.loadCurrentPosition();
                                  _updateState(() => _isFullScreen = true);
                                  _recenter();
                                },
                        ),
                        const SizedBox(height: 14),
                        GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1.28,
                          children: [
                            StatTile(
                              label: 'Jarak',
                              value: formatDistance(c.distanceMeters),
                              icon: Icons.route,
                              valueColor: AppColors.signOrange,
                            ),
                            StatTile(
                              label: 'Waktu',
                              value: formatDuration(c.elapsedSeconds),
                              icon: Icons.timer_outlined,
                            ),
                            StatTile(
                              label: 'Kecepatan',
                              value: formatSpeed(c.currentSpeedKmh),
                              icon: Icons.speed,
                            ),
                            StatTile(
                              label: 'Rata-rata',
                              value: formatSpeed(c.avgSpeedKmh),
                              icon: Icons.show_chart,
                            ),
                            StatTile(
                              label: 'Elevasi',
                              value:
                                  '${c.elevationGainMeters.toStringAsFixed(0)} m',
                              icon: Icons.terrain_outlined,
                            ),
                            StatTile(
                              label: c.mode.isVehicle ? 'Estimasi BBM' : 'Kalori',
                              value: c.mode.isVehicle
                                  ? '${formatDecimal(c.fuelLiters, digits: 2)} L'
                                  : '${formatNumber(c.calories)} kkal',
                              icon: c.mode.isVehicle
                                  ? Icons.local_gas_station_outlined
                                  : Icons.local_fire_department_outlined,
                            ),
                          ],
                        ),
                        if (c.stoppedSeconds > 0) ...[
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Chip(
                              avatar: const Icon(Icons.pause_circle_outline),
                              label: Text(
                                'Total berhenti ${formatDuration(c.stoppedSeconds)}',
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        KayuhCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Column(
                            children: [
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                secondary: const Icon(Icons.traffic_outlined),
                                title: const Text('Auto-pause'),
                                subtitle: const Text(
                                  'Berhenti di lampu merah, waktu & jarak ikut berhenti.',
                                ),
                                value: widget.settings.autoPauseEnabled,
                                onChanged: (value) {
                                  widget.onSettingsChanged(
                                    widget.settings.copyWith(
                                      autoPauseEnabled: value,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        if (c.laps.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              c.mode.isVehicle ? 'Titik tanda' : 'Lap',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ...c.laps.map(
                            (lap) => KayuhCard(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: EdgeInsets.zero,
                              child: ListTile(
                                dense: true,
                                leading: CircleAvatar(
                                  radius: 15,
                                  backgroundColor:
                                      AppColors.signOrange.withValues(alpha: 0.14),
                                  child: Text(
                                    '${lap.number}',
                                    style: const TextStyle(
                                      color: AppColors.signOrange,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                title: Text(formatDistance(lap.distanceMeters)),
                                trailing: Text(formatDuration(lap.durationSeconds)),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        if (!c.isActive)
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _startWithCountdown,
                              icon: const Icon(Icons.play_arrow),
                              label: Text(c.mode.startLabel),
                            ),
                          )
                        else ...[
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _confirmDiscard,
                                  icon: const Icon(Icons.delete_outline),
                                  label: const Text('Buang'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: c.addLap,
                                  icon: const Icon(Icons.flag_outlined),
                                  label: Text(
                                    c.mode.isVehicle ? 'Tandai' : 'Lap',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: FilledButton.icon(
                                  onPressed: c.state ==
                                          RecordingState.recording
                                      ? c.pause
                                      : c.resume,
                                  icon: Icon(
                                    c.state == RecordingState.recording
                                        ? Icons.pause
                                        : Icons.play_arrow,
                                  ),
                                  label: Text(
                                    c.state == RecordingState.recording
                                        ? 'Jeda'
                                        : 'Lanjut',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _confirmFinish,
                              icon: const Icon(Icons.stop),
                              label: const Text('Selesaikan Aktivitas'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
  }
}
