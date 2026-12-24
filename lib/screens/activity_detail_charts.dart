part of 'activity_detail_screen.dart';

extension _ActivityDetailCharts on _ActivityDetailScreenState {
  Widget _elevationPanel(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final elevations = _activity.points.map((p) => p.elevation).toList();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: elevations.length < 2
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'Data elevasi tidak cukup.',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          : Column(
              children: [
                SizedBox(
                  height: 130,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _ElevationPainter(
                      elevations,
                      AppColors.signOrange,
                      scheme.outlineVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _elevationCaption(
                      context,
                      'Terendah',
                      '${elevations.reduce(math.min).toStringAsFixed(0)} m',
                    ),
                    _elevationCaption(
                      context,
                      'Kenaikan',
                      '${_activity.elevationGainMeters.toStringAsFixed(0)} m',
                    ),
                    _elevationCaption(
                      context,
                      'Tertinggi',
                      '${elevations.reduce(math.max).toStringAsFixed(0)} m',
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _elevationCaption(
    BuildContext context,
    String label,
    String value,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
      ],
    );
  }

  Widget _splitsPanel(
    BuildContext context,
    List<(int, int, double)> splits,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: splits.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 20,
              ),
              child: Text(
                'Belum ada split penuh 1 km.',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 56,
                        child: Text('KM', style: _columnLabelStyle(context)),
                      ),
                      Expanded(
                        child: Text(
                          'KECEPATAN',
                          style: _columnLabelStyle(context),
                        ),
                      ),
                      Text('WAKTU', style: _columnLabelStyle(context)),
                    ],
                  ),
                ),
                for (final split in splits) ...[
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: 16,
                    endIndent: 16,
                    color: scheme.outlineVariant,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 56,
                          child: Text(
                            '${split.$1}',
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            formatSpeed(split.$3),
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        Text(
                          formatDuration(split.$2),
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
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

  TextStyle _columnLabelStyle(BuildContext context) {
    return TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontSize: 10,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.2,
    );
  }
}

class _ElevationPainter extends CustomPainter {
  final List<double> elevations;
  final Color color;
  final Color gridColor;

  const _ElevationPainter(this.elevations, this.color, this.gridColor);

  @override
  void paint(Canvas canvas, Size size) {
    if (elevations.length < 2) return;
    final minE = elevations.reduce(math.min);
    final maxE = elevations.reduce(math.max);
    final range = (maxE - minE).abs() < 1 ? 1.0 : maxE - minE;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    Offset pointAt(int i) {
      final x = size.width * i / (elevations.length - 1);
      final y = size.height -
          ((elevations[i] - minE) / range) * (size.height - 18) -
          9;
      return Offset(x, y);
    }

    final fill = Path()..moveTo(0, size.height);
    for (var i = 0; i < elevations.length; i++) {
      final point = pointAt(i);
      fill.lineTo(point.dx, point.dy);
    }
    fill
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = color.withValues(alpha: 0.10));

    final line = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
    for (var i = 1; i < elevations.length; i++) {
      final point = pointAt(i);
      line.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ElevationPainter oldDelegate) =>
      oldDelegate.elevations != elevations ||
      oldDelegate.color != color ||
      oldDelegate.gridColor != gridColor;
}
