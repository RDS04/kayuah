part of 'home_screen.dart';

extension _HomeStatsCards on HomeScreenState {
  Widget _statisticsCard({
    required DailyStat selectedStat,
    required bool selectedIsFuture,
  }) {
    final settings = widget.settings;
    final scheme = Theme.of(context).colorScheme;
    final isTodaySelected = isSameDay(_selectedDay, DateTime.now());
    final demoActive = _demoTargetReached && isTodaySelected;
    final effectiveCalories =
        demoActive && selectedStat.calories < settings.dailyCalorieTarget
            ? settings.dailyCalorieTarget.toDouble()
            : selectedStat.calories;
    final targetReached = !selectedIsFuture &&
        settings.dailyCalorieTarget > 0 &&
        effectiveCalories >= settings.dailyCalorieTarget;
    final calorieFraction = settings.dailyCalorieTarget <= 0
        ? 0.0
        : effectiveCalories / settings.dailyCalorieTarget;
    final stepsFraction = settings.stepsTarget <= 0
        ? 0.0
        : selectedStat.steps / settings.stepsTarget;
    final activeFraction = settings.activeMinutesTarget <= 0
        ? 0.0
        : selectedStat.activeMinutes / settings.activeMinutesTarget;
    final snackCount =
        selectedIsFuture ? 0 : (effectiveCalories / 150).floor();
    final activeHours = (selectedStat.activeMinutes / 60).floor();

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            scheme.surface,
            const Color(0xFFF3F6F9),
          ],
        ),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Kesehatan',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 8),
              if (!isSameDay(_selectedDay, DateTime.now()))
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(formatDate(_selectedDay)),
                ),
              const Spacer(),
              IconButton(
                tooltip: 'Mulai Rekam Rute',
                onPressed: widget.onStartRecording,
                icon: const Icon(Icons.add_circle_outline, size: 28),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (targetReached)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.forest.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.forest.withValues(alpha: 0.35),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.emoji_events_rounded,
                    color: AppColors.forest,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Target kalori hari ini tercapai',
                      style: TextStyle(
                        color: AppColors.forest,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Center(
            child: SizedBox(
              width: 260,
              height: 224,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 220,
                    height: 215,
                    child: AnimatedBuilder(
                      animation: _healthSweepController,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _HealthStadiumRingsPainter(
                            fractions: [
                              _animatedTrackFraction(
                                  selectedIsFuture ? 0 : calorieFraction),
                              _animatedTrackFraction(
                                  selectedIsFuture ? 0 : stepsFraction),
                              _animatedTrackFraction(
                                  selectedIsFuture ? 0 : activeFraction),
                            ],
                            colors: const [
                              Color(0xFFFF4D2D),
                              Color(0xFF8CE02C),
                              Color(0xFF25B5F5),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Positioned(
                    right: 4,
                    bottom: 6,
                    child: Container(
                      width: 60,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cookie_outlined,
                            color: Color(0xFFC88743),
                            size: 26,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'x$snackCount',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _healthStatColumn(
                        icon: Icons.local_fire_department,
                        color: const Color(0xFFFF4D2D),
                        label: 'Kalori',
                        value: selectedIsFuture
                            ? '0'
                            : formatNumber(effectiveCalories),
                        target:
                            '/${formatNumber(settings.dailyCalorieTarget)} kcal',
                        onTap: () => _openTargetSettings(TargetSection.kalori),
                      ),
                    ),
                    Expanded(
                      child: _healthStatColumn(
                        icon: Icons.directions_run,
                        color: const Color(0xFF8CE02C),
                        label: 'Langkah',
                        value: selectedIsFuture
                            ? '0'
                            : formatNumber(selectedStat.steps),
                        target:
                            '/${formatNumber(settings.stepsTarget)} langkah',
                        onTap: () => _openTargetSettings(TargetSection.langkah),
                      ),
                    ),
                    Expanded(
                      child: _healthStatColumn(
                        icon: Icons.access_time_filled,
                        color: const Color(0xFF25B5F5),
                        label: 'Waktu...',
                        value: selectedIsFuture
                            ? '0'
                            : '${selectedStat.activeMinutes.round()}',
                        target:
                            '/${settings.activeMinutesTarget.round()} mnt',
                        onTap: () => _openTargetSettings(TargetSection.waktu),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Divider(
                  height: 1,
                  color: scheme.outlineVariant.withValues(alpha: 0.45),
                ),
                InkWell(
                  onTap: () => _openTargetSettings(TargetSection.waktu),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.accessibility_new,
                          color: Color(0xFF1EC7D8),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Jeda aktif ($activeHours jam)',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          color: scheme.onSurfaceVariant,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < _weekStats.length; i++)
                Expanded(child: _dayRing(_weekStats[i])),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOMBOL CONTOH ANIMASI TARGET',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _triggerDemoTargetReached,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.signOrange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          textStyle: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        child: const Text('Capai target hari ini'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _replayTargetAnimation,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          textStyle: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        child: const Text('Putar ulang animasi'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _healthStatColumn({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    required String target,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 15),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 14,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              target,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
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
              width: 34,
              height: 34,
              child: CustomPaint(
                painter: _ActivityRingsPainter(
                  fractions: fractions,
                  colors: const [
                    Color(0xFFFF4D2D),
                    Color(0xFF8CE02C),
                    Color(0xFF25B5F5),
                  ],
                  trackColor:
                      Theme.of(context).colorScheme.outlineVariant,
                  future: future,
                  strokeWidth: 3.8,
                  gap: 2.0,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${stat.date.day}',
              style: TextStyle(
                fontSize: 11,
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
}

class _ActivityRingsPainter extends CustomPainter {
  final List<double> fractions;
  final List<Color> colors;
  final Color trackColor;
  final bool future;
  final double strokeWidth;
  final double gap;

  const _ActivityRingsPainter({
    required this.fractions,
    required this.colors,
    required this.trackColor,
    required this.future,
    this.strokeWidth = 17,
    this.gap = 7,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    var radius = size.shortestSide / 2 - strokeWidth / 2 - 2;

    if (future) {
      canvas.save();
      canvas.clipPath(
        Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
      );
      final hatchPaint = Paint()
        ..color = trackColor.withValues(alpha: 0.65)
        ..strokeWidth = 1.4;
      for (var x = -size.height; x < size.width + size.height; x += 9) {
        canvas.drawLine(
          Offset(x, size.height),
          Offset(x + size.height, 0),
          hatchPaint,
        );
      }
      canvas.restore();
    }

    for (var i = 0; i < fractions.length; i++) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..color = trackColor.withValues(alpha: future ? 0.45 : 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
      final fraction = future ? 0.0 : fractions[i].clamp(0.0, 1.0);
      if (fraction > 0) {
        canvas.drawArc(
          rect,
          -math.pi / 2,
          math.pi * 2 * fraction,
          false,
          Paint()
            ..color = colors[i]
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeCap = StrokeCap.round,
        );
      }
      radius -= strokeWidth + gap;
    }
  }

  @override
  bool shouldRepaint(_ActivityRingsPainter oldDelegate) =>
      oldDelegate.fractions != fractions ||
      oldDelegate.colors != colors ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.future != future ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.gap != gap;
}
