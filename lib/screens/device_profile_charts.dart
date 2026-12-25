part of 'device_profile_screen.dart';

extension _DeviceProfileCharts on DeviceProfileScreenState {
  Widget _activitiesRow() {
    final scheme = Theme.of(context).colorScheme;
    final latest = _activities.isEmpty ? null : _activities.first;
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => HistoryScreen(settings: widget.settings),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(
              Icons.show_chart,
              size: 26,
              color: scheme.onSurface,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Aktivitas',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _loadingActivities
                        ? 'Memuat…'
                        : latest == null
                            ? 'Belum ada aktivitas tersimpan'
                            : '${latest.title} · '
                                '${formatDateTime(latest.startTime)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, {String? subtitle}) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.2,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _panel({
    required Widget child,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry margin = const EdgeInsets.symmetric(horizontal: 16),
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: margin,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: child,
    );
  }

  Widget _recordsPanel() {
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

    final scheme = Theme.of(context).colorScheme;
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ModePicker(
            selected: _recordMode,
            compact: true,
            onChanged: (mode) => _updateState(() => _recordMode = mode),
          ),
          const SizedBox(height: 14),
          if (_loadingActivities)
            const Center(child: CircularProgressIndicator())
          else if (activities.isEmpty)
            Text(
              'Belum ada rekor ${_recordMode.label.toLowerCase()}.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            )
          else ...[
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _recordCell(
                      'TERJAUH',
                      formatDistance(longest!.distanceMeters),
                      longest.title,
                    ),
                  ),
                  VerticalDivider(
                    width: 28,
                    thickness: 1,
                    color: scheme.outlineVariant,
                  ),
                  Expanded(
                    child: _recordCell(
                      'TERLAMA',
                      formatDuration(longestTime!.durationSeconds),
                      longestTime.title,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 28, color: scheme.outlineVariant),
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _recordCell(
                      'ELEVASI TERTINGGI',
                      '${highest!.elevationGainMeters.toStringAsFixed(0)} m',
                      highest.title,
                    ),
                  ),
                  VerticalDivider(
                    width: 28,
                    thickness: 1,
                    color: scheme.outlineVariant,
                  ),
                  Expanded(
                    child: _recordCell(
                      'TERCEPAT',
                      formatSpeed(fastest!.maxSpeedKmh),
                      fastest.title,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _recordCell(String label, String value, String subtitle) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
        ),
      ],
    );
  }

  Widget _chartsPanel() {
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

    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
            'Per bulan · ${now.year}',
            style: const TextStyle(fontWeight: FontWeight.w800),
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
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Per tahun',
            style: TextStyle(fontWeight: FontWeight.w800),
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
              color: AppColors.signOrange,
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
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
    final scheme = Theme.of(context).colorScheme;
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
                borderRadius: BorderRadius.circular(6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      values[i] <= 0
                          ? ''
                          : formatDecimal(values[i], digits: 0),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: i == selectedIndex
                            ? AppColors.signOrange
                            : scheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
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
                            : scheme.onSurfaceVariant.withValues(alpha: 0.35),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(3),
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
                            ? FontWeight.w800
                            : FontWeight.w600,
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
