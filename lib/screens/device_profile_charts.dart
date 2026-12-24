part of 'device_profile_screen.dart';

extension _DeviceProfileCharts on DeviceProfileScreenState {
  Widget _recordsCard() {
    final activities =
        _activities.where((a) => a.mode == _recordMode).toList();
    ActivityModel? longest;
    ActivityModel? longestTime;
    ActivityModel? highest;
    ActivityModel? fastest;
    for (final activity in activities) {
      if (longest == null ||
          activity.distanceMeters > longest.distanceMeters) {
        longest = activity;
      }
      if (longestTime == null ||
          activity.durationSeconds > longestTime.durationSeconds) {
        longestTime = activity;
      }
      if (highest == null ||
          activity.elevationGainMeters > highest.elevationGainMeters) {
        highest = activity;
      }
      if (fastest == null || activity.maxSpeedKmh > fastest.maxSpeedKmh) {
        fastest = activity;
      }
    }

    return KayuhCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(
            title: 'Rekor pribadi',
            subtitle: 'Dihitung dari database aktivitas di HP ini.',
          ),
          const SizedBox(height: 12),
          ModePicker(
            selected: _recordMode,
            compact: true,
            onChanged: (mode) => _updateState(() => _recordMode = mode),
          ),
          const SizedBox(height: 14),
          if (_loadingActivities)
            const Center(child: CircularProgressIndicator())
          else if (activities.isEmpty)
            Text('Belum ada rekor ${_recordMode.label.toLowerCase()}.')
          else
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.55,
              children: [
                _recordTile(
                  Icons.route,
                  'Terjauh',
                  formatDistance(longest!.distanceMeters),
                  longest.title,
                ),
                _recordTile(
                  Icons.timer_outlined,
                  'Terlama',
                  formatDuration(longestTime!.durationSeconds),
                  longestTime.title,
                ),
                _recordTile(
                  Icons.terrain_outlined,
                  'Elevasi tertinggi',
                  '${highest!.elevationGainMeters.toStringAsFixed(0)} m',
                  highest.title,
                ),
                _recordTile(
                  Icons.bolt_outlined,
                  'Tercepat',
                  formatSpeed(fastest!.maxSpeedKmh),
                  fastest.title,
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _recordTile(
    IconData icon,
    String label,
    String value,
    String subtitle,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.signOrange.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.signOrange.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.signOrange, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _chartsCard() {
    final now = DateTime.now();
    final monthly = List<double>.filled(12, 0);
    final years = [now.year - 3, now.year - 2, now.year - 1, now.year];
    final yearly = {for (final year in years) year: 0.0};

    for (final activity in _activities) {
      if (activity.mode != _chartMode) continue;
      if (activity.startTime.year == now.year) {
        monthly[activity.startTime.month - 1] +=
            activity.distanceMeters / 1000;
      }
      if (yearly.containsKey(activity.startTime.year)) {
        yearly[activity.startTime.year] =
            yearly[activity.startTime.year]! + activity.distanceMeters / 1000;
      }
    }

    final selectedMonth = _selectedMonth ?? now.month - 1;
    final selectedYear = _selectedYear ?? now.year;

    return KayuhCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            title: 'Statistik jarak',
            subtitle:
                'Grafik ${_chartMode.label.toLowerCase()} per bulan ${now.year} dan per tahun. Ketuk batang untuk detail.',
          ),
          const SizedBox(height: 12),
          ModePicker(
            selected: _chartMode,
            compact: true,
            onChanged: (mode) {
              _updateState(() {
                _chartMode = mode;
                _selectedMonth = null;
                _selectedYear = null;
              });
            },
          ),
          const SizedBox(height: 18),
          Text(
            'Per bulan Â· ${now.year}',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          _barChart(
            values: monthly,
            labels: monthShortNames,
            selectedIndex: selectedMonth,
            onSelected: (index) => _updateState(() => _selectedMonth = index),
          ),
          const SizedBox(height: 8),
          Text(
            '${monthNames[selectedMonth]} ${now.year}: '
            '${formatDecimal(monthly[selectedMonth])} km',
            style: const TextStyle(
              color: AppColors.signOrange,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Per tahun',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          _barChart(
            values: years.map((year) => yearly[year] ?? 0).toList(),
            labels: years.map((year) => '$year').toList(),
            selectedIndex: years.indexOf(selectedYear),
            onSelected: (index) {
              _updateState(() => _selectedYear = years[index]);
            },
          ),
          const SizedBox(height: 8),
          Text(
            'Tahun $selectedYear: '
            '${formatDecimal(yearly[selectedYear] ?? 0)} km',
            style: const TextStyle(
              color: AppColors.forest,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _barChart({
    required List<double> values,
    required List<String> labels,
    required int selectedIndex,
    required ValueChanged<int> onSelected,
  }) {
    final maxValue = values.fold<double>(0, math.max);
    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: InkWell(
                onTap: () => onSelected(i),
                borderRadius: BorderRadius.circular(10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      values[i] <= 0
                          ? ''
                          : formatDecimal(values[i], digits: 0),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: i == selectedIndex
                            ? AppColors.signOrange
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: values.length > 6 ? 16 : 34,
                      height: maxValue <= 0
                          ? 5
                          : 8 + (values[i] / maxValue) * 92,
                      decoration: BoxDecoration(
                        color: i == selectedIndex
                            ? AppColors.signOrange
                            : AppColors.forest.withValues(alpha: 0.55),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      labels[i],
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: values.length > 6 ? 10 : 12,
                        fontWeight: i == selectedIndex
                            ? FontWeight.w900
                            : FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
