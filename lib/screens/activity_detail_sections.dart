part of 'activity_detail_screen.dart';

extension _ActivityDetailSections on _ActivityDetailScreenState {
  Widget _buildDetailsSection(
    List<(int, int, double)> splits,
    String energyLabel,
    String energyValue,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final userName = widget.settings.userName.trim().isNotEmpty
        ? widget.settings.userName.trim()
        : 'Pengendara Kayuh';
    final initial = userName.substring(0, 1).toUpperCase();
    final totalSeconds = _activity.durationSeconds + _activity.stoppedSeconds;
    final distKm = _activity.distanceMeters / 1000;
    final speeds = _speedSeries;
    final elevations = _activity.points.map((p) => p.elevation).toList();
    final effortRatio = _activity.maxSpeedKmh <= 0
        ? 0.5
        : (_activity.avgSpeedKmh / _activity.maxSpeedKmh).clamp(0.2, 0.92);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.signOrange.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.auto_awesome,
                        color: AppColors.signOrange,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Telah ditambahkan ke Tahun Olahraga Anda',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
                          ),
                          Text(
                            'Lihat sorotan yang telah Anda kumpulkan sejauh ini',
                            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: scheme.onSurfaceVariant, size: 18),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: AppColors.signOrange,
                    child: Text(
                      initial,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(userName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                        Text(
                          '${_activity.mode.label} · ${formatDateTime(_activity.startTime)} · Sumatera Barat',
                          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                _activity.title,
                style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: -0.4),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.workspace_premium, color: Color(0xFFD48800), size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _activity.elevationGainMeters >= 20
                            ? 'Pendakian terbesar Anda sepanjang masa!'
                            : 'Rekaman rute tersimpan lengkap di akun Anda!',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _stravaMetricPair(
                'Jarak',
                formatDistance(_activity.distanceMeters),
                'Kenaikan Elevasi',
                '${_activity.elevationGainMeters.toStringAsFixed(0)} m',
              ),
              const SizedBox(height: 14),
              _stravaMetricPair(
                'Waktu Bergerak',
                formatDuration(_activity.durationSeconds),
                'Kecepatan Rata2',
                formatSpeed(_activity.avgSpeedKmh),
              ),
              const SizedBox(height: 14),
              _stravaMetricPair(
                energyLabel,
                energyValue,
                'Elevasi Maks',
                '${_maxElevationMeters.toStringAsFixed(0)} m',
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _companions.isEmpty
                          ? 'Dengan seseorang yang tidak merekam?'
                          : 'Bersama: ${_companions.join(', ')}',
                      style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _addCompanionDialog,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      side: const BorderSide(color: AppColors.signOrange),
                      foregroundColor: AppColors.signOrange,
                    ),
                    child: const Text('Tambahkan Orang Lain', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(height: 1),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  IconButton(
                    onPressed: () => _updateState(() => _liked = !_liked),
                    icon: Icon(
                      _liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                      color: _liked ? AppColors.signOrange : scheme.onSurfaceVariant,
                    ),
                  ),
                  IconButton(
                    onPressed: _pickPhoto,
                    icon: Icon(Icons.photo_camera_outlined, color: scheme.onSurfaceVariant),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ShareStudioScreen(activity: _activity, settings: widget.settings),
                      ),
                    ),
                    icon: Icon(Icons.share_outlined, color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ],
          ),
        ),
        _insightsSection(effortRatio),
        _effortRow(scheme),
        _dividerBand(scheme),
        _resultsSection(splits, scheme),
        _dividerBand(scheme),
        _speedSection(speeds, elevations, distKm, totalSeconds, scheme),
        _dividerBand(scheme),
        _elevationSection(elevations, distKm, scheme),
        _dividerBand(scheme),
        _replayAndPhotoSection(scheme),
      ],
    );
  }

  Widget _stravaMetricPair(String l1, String v1, String l2, String v2) {
    Widget cell(String l, String v) => Expanded(
          child: Column(
            children: [
              Text(l, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 2),
              Text(v, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
            ],
          ),
        );
    return Row(children: [cell(l1, v1), cell(l2, v2)]);
  }

  Widget _replayAndPhotoSection(ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _activity.points.length < 2 ? null : _toggleReplay,
                  icon: Icon(_replaying ? Icons.pause : Icons.play_arrow),
                  label: Text(_replaying ? 'Jeda putar ulang' : 'Putar ulang rute'),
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
            minHeight: 6,
            borderRadius: BorderRadius.circular(99),
            backgroundColor: scheme.outlineVariant,
            valueColor: const AlwaysStoppedAnimation(AppColors.signOrange),
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(height: 190, width: double.infinity, child: _photoWidget()),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _pickPhoto,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Pilih foto'),
              ),
              if (_activity.hasPhoto)
                TextButton.icon(
                  onPressed: () => _savePhotoPath(null),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniCount(String label, String val) => Column(
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 2),
          Text(val, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        ],
      );

  Widget _kvRow(String label, String value, ColorScheme scheme) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(color: scheme.onSurfaceVariant)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
          ],
        ),
      );

  Widget _dividerBand(ColorScheme scheme) => Container(
        height: 8,
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
      );

  Future<void> _addCompanionDialog() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambahkan Teman'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Nama teman bersepeda'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Tambah')),
        ],
      ),
    );
    ctrl.dispose();
    if (name != null && name.isNotEmpty) {
      _updateState(() => _companions.add(name));
    }
  }

  Future<void> _pickEffortRating() async {
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Seberapa berat aktivitas ini? (1–10)'),
        content: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 1; i <= 10; i++)
              ChoiceChip(
                label: Text('$i'),
                selected: _effortRating == i,
                onSelected: (_) => Navigator.pop(ctx, i),
              ),
          ],
        ),
      ),
    );
    if (picked != null) _updateState(() => _effortRating = picked);
  }
}
