part of 'home_screen.dart';

extension _HomeStatsCards on HomeScreenState {
  Widget _statisticsCard({
    required DailyStat selectedStat,
    required bool selectedIsFuture,
  }) {
    final settings = widget.settings;
    final calorieFraction = settings.dailyCalorieTarget <= 0
        ? 0.0
        : selectedStat.calories / settings.dailyCalorieTarget;
    final stepsFraction = settings.stepsTarget <= 0
        ? 0.0
        : selectedStat.steps / settings.stepsTarget;
    final activeFraction = settings.activeMinutesTarget <= 0
        ? 0.0
        : selectedStat.activeMinutes / settings.activeMinutesTarget;

    return KayuhCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: SectionTitle(
                  title: 'Statistik',
                  subtitle: 'Ketuk hari, kalori, langkah, atau jam aktif.',
                ),
              ),
              Chip(
                visualDensity: VisualDensity.compact,
                label: Text(
                  isSameDay(_selectedDay, DateTime.now())
                      ? 'Hari ini'
                      : formatDate(_selectedDay),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < _weekStats.length; i++)
                Expanded(child: _dayRing(_weekStats[i])),
            ],
          ),
          const SizedBox(height: 18),
          Center(
            child: SizedBox(
              width: 218,
              height: 218,
              child: CustomPaint(
                painter: _ActivityRingsPainter(
                  fractions: [calorieFraction, stepsFraction, activeFraction],
                  colors: const [
                    AppColors.signOrange,
                    AppColors.leaf,
                    AppColors.river,
                  ],
                  trackColor:
                      Theme.of(context).colorScheme.outlineVariant,
                  future: selectedIsFuture,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const KayuhLogo(size: 44),
                      const SizedBox(height: 5),
                      Text(
                        selectedIsFuture
                            ? 'Belum tiba'
                            : '${(calorieFraction.clamp(0, 1) * 100).round()}%',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                        ),
                      ),
                      Text(
                        selectedIsFuture ? 'cincin kosong' : 'kalori',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ringLegend(
                  icon: Icons.local_fire_department,
                  color: AppColors.signOrange,
                  label: 'Kalori',
                  value:
                      '${formatNumber(selectedStat.calories)} / ${formatNumber(settings.dailyCalorieTarget)} kkal',
                  fraction: calorieFraction,
                  remaining: selectedIsFuture
                      ? 'Hari belum tiba'
                      : _remainingText(
                          settings.dailyCalorieTarget - selectedStat.calories,
                          'kkal lagi',
                        ),
                  onTap: () => _openTargetSettings(TargetSection.kalori),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ringLegend(
                  icon: Icons.directions_walk,
                  color: AppColors.leaf,
                  label: 'Langkah',
                  value:
                      '${formatNumber(selectedStat.steps)} / ${formatNumber(settings.stepsTarget)}',
                  fraction: stepsFraction,
                  remaining: selectedIsFuture
                      ? 'Hari belum tiba'
                      : _remainingText(
                          settings.stepsTarget - selectedStat.steps,
                          'langkah lagi',
                        ),
                  onTap: () => _openTargetSettings(TargetSection.langkah),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ringLegend(
                  icon: Icons.schedule,
                  color: AppColors.river,
                  label: 'Jam aktif',
                  value:
                      '${formatDecimal(selectedStat.activeMinutes / 60)} / ${formatDecimal(settings.activeMinutesTarget / 60)} jam',
                  fraction: activeFraction,
                  remaining: selectedIsFuture
                      ? 'Hari belum tiba'
                      : _remainingText(
                          settings.activeMinutesTarget -
                              selectedStat.activeMinutes,
                          'menit lagi',
                        ),
                  onTap: () => _openTargetSettings(TargetSection.waktu),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            selectedStat.isSample
                ? 'Sebagian angka harian masih data contoh berlabel. Nanti tersinkron dari Redmi Watch 3 lewat Mi Fitness / Health Connect.'
                : 'Langkah dan jam aktif sepanjang hari nantinya tersinkron dari Redmi Watch 3 lewat Mi Fitness / Health Connect.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayRing(DailyStat stat) {
    final settings = widget.settings;
    final selected = isSameDay(stat.date, _selectedDay);
    final future = stat.date.isAfter(dateOnly(DateTime.now()));
    final fullStat = _statFor(stat.date);
    final fractions = [
      settings.dailyCalorieTarget <= 0
          ? 0.0
          : fullStat.calories / settings.dailyCalorieTarget,
      settings.stepsTarget <= 0 ? 0.0 : fullStat.steps / settings.stepsTarget,
      settings.activeMinutesTarget <= 0
          ? 0.0
          : fullStat.activeMinutes / settings.activeMinutesTarget,
    ];
    final labels = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];
    return InkWell(
      onTap: () => _updateState(() => _selectedDay = dateOnly(stat.date)),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            Text(
              labels[stat.date.weekday - 1],
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: selected
                    ? AppColors.signOrange
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: 38,
              height: 38,
              child: CustomPaint(
                painter: _ActivityRingsPainter(
                  fractions: fractions,
                  colors: const [
                    AppColors.signOrange,
                    AppColors.leaf,
                    AppColors.river,
                  ],
                  trackColor:
                      Theme.of(context).colorScheme.outlineVariant,
                  future: future,
                  strokeWidth: 4.2,
                  gap: 2.2,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${stat.date.day}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                color: selected
                    ? AppColors.signOrange
                    : future
                        ? Theme.of(context).colorScheme.outline
                        : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _remainingText(double remaining, String suffix) {
    if (remaining <= 0) return 'Cincin tertutup';
    return 'Sisa ${formatNumber(remaining)} $suffix';
  }

  Widget _ringLegend({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    required double fraction,
    required String remaining,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                const Icon(Icons.tune, size: 14),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(fontSize: 12, height: 1.3),
            ),
            const SizedBox(height: 3),
            Text(
              '${(fraction.clamp(0, 1) * 100).round()}% Â· $remaining',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 11,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

}
