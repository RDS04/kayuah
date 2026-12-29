part of 'device_profile_screen.dart';

extension _DeviceProfileWeekly on DeviceProfileScreenState {
  Widget _weekStatCell(String label, String value) {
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
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 23,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _weeklySection() {
    final scheme = Theme.of(context).colorScheme;
    final week = _weekly[_selectedWeek];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _weekRangeLabel(_selectedWeek),
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _weekStatCell(
                    'Jarak',
                    '${formatDecimal(week.distanceKm)} km',
                  ),
                ),
                VerticalDivider(
                  width: 24,
                  thickness: 1,
                  color: scheme.outlineVariant,
                ),
                Expanded(
                  child: _weekStatCell(
                    'Waktu',
                    _formatWeekTime(week.minutes),
                  ),
                ),
                VerticalDivider(
                  width: 24,
                  thickness: 1,
                  color: scheme.outlineVariant,
                ),
                Expanded(
                  child: _weekStatCell(
                    'Kenaikan Elevasi',
                    '${formatNumber(week.elevationMeters)} m',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 190,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    final index = _WeeklyChartPainter.indexForX(
                      details.localPosition.dx,
                      constraints.maxWidth,
                      _weekly.length,
                    );
                    if (index != null) {
                      _updateState(() => _selectedWeek = index);
                    }
                  },
                  child: CustomPaint(
                    size: Size(constraints.maxWidth, 190),
                    painter: _WeeklyChartPainter(
                      values: _weekly.map((w) => w.distanceKm).toList(),
                      selectedIndex: _selectedWeek,
                      weekStarts: List.generate(12, _weekStart),
                      lineColor: AppColors.signOrange,
                      gridColor: scheme.outlineVariant,
                      labelColor: scheme.onSurfaceVariant,
                      pointFill: scheme.surface,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Dihitung dari rekaman ${_profileMode.label} tersimpan. '
            'Ketuk titik grafik untuk mengganti minggu.',
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Grafik garis jarak mingguan, digambar manual agar tanpa paket baru.
class _WeeklyChartPainter extends CustomPainter {
  final List<double> values;
  final int selectedIndex;
  final List<DateTime> weekStarts;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;
  final Color pointFill;

  const _WeeklyChartPainter({
    required this.values,
    required this.selectedIndex,
    required this.weekStarts,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
    required this.pointFill,
  });

  static const double _leftPad = 46;
  static const double _rightPad = 14;
  static const double _topPad = 24;
  static const double _bottomPad = 24;

  static int? indexForX(double x, double width, int count) {
    if (count <= 1) return 0;
    final plotWidth = width - _leftPad - _rightPad;
    final step = plotWidth / (count - 1);
    final index = ((x - _leftPad) / step).round();
    if (index < 0 || index >= count) return null;
    return index;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final plotWidth = size.width - _leftPad - _rightPad;
    final plotHeight = size.height - _topPad - _bottomPad;
    final maxValue = values.fold<double>(0, math.max);
    final topValue = maxValue <= 0 ? 1.0 : maxValue * 1.15;

    double xFor(int i) =>
        _leftPad +
        (values.length == 1 ? 0 : plotWidth * i / (values.length - 1));
    double yFor(double value) =>
        _topPad + plotHeight * (1 - value / topValue);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (final fraction in [0.0, 0.5, 1.0]) {
      final y = _topPad + plotHeight * (1 - fraction);
      canvas.drawLine(
        Offset(_leftPad, y),
        Offset(size.width - _rightPad, y),
        gridPaint,
      );
      final label = '${(topValue * fraction).round()} km';
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(color: labelColor, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(_leftPad - painter.width - 8, y - painter.height / 2),
      );
    }

    final selectedX = xFor(selectedIndex);
    canvas.drawLine(
      Offset(selectedX, _topPad),
      Offset(selectedX, _topPad + plotHeight),
      Paint()
        ..color = lineColor.withValues(alpha: 0.55)
        ..strokeWidth = 1,
    );

    final areaPath = Path()..moveTo(xFor(0), yFor(values.first));
    for (var i = 1; i < values.length; i++) {
      areaPath.lineTo(xFor(i), yFor(values[i]));
    }
    areaPath
      ..lineTo(xFor(values.length - 1), _topPad + plotHeight)
      ..lineTo(xFor(0), _topPad + plotHeight)
      ..close();
    canvas.drawPath(
      areaPath,
      Paint()..color = lineColor.withValues(alpha: 0.07),
    );

    final linePath = Path()..moveTo(xFor(0), yFor(values.first));
    for (var i = 1; i < values.length; i++) {
      linePath.lineTo(xFor(i), yFor(values[i]));
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = lineColor
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );

    for (var i = 0; i < values.length; i++) {
      final center = Offset(xFor(i), yFor(values[i]));
      if (i == selectedIndex) {
        canvas.drawCircle(
          center,
          8,
          Paint()..color = lineColor.withValues(alpha: 0.22),
        );
        canvas.drawCircle(center, 4.5, Paint()..color = lineColor);
      } else {
        canvas.drawCircle(center, 4, Paint()..color = pointFill);
        canvas.drawCircle(
          center,
          4,
          Paint()
            ..color = lineColor
            ..strokeWidth = 1.8
            ..style = PaintingStyle.stroke,
        );
      }
    }

    final valueLabel =
        '${formatDecimal(values[selectedIndex], digits: 0)} km';
    final valuePainter = TextPainter(
      text: TextSpan(
        text: valueLabel,
        style: TextStyle(
          color: lineColor,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final labelX = (selectedX - valuePainter.width / 2)
        .clamp(_leftPad, size.width - _rightPad - valuePainter.width)
        .toDouble();
    valuePainter.paint(canvas, Offset(labelX, 2));

    for (var i = 0; i < weekStarts.length; i++) {
      final month = weekStarts[i].month;
      final previousMonth = i == 0 ? null : weekStarts[i - 1].month;
      if (i != 0 && month == previousMonth) continue;
      final painter = TextPainter(
        text: TextSpan(
          text: monthShortNames[month - 1],
          style: TextStyle(color: labelColor, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = (xFor(i) - painter.width / 2)
          .clamp(_leftPad, size.width - _rightPad - painter.width)
          .toDouble();
      painter.paint(canvas, Offset(x, size.height - _bottomPad + 6));
    }
  }

  @override
  bool shouldRepaint(_WeeklyChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.labelColor != labelColor ||
        oldDelegate.pointFill != pointFill;
  }
}
