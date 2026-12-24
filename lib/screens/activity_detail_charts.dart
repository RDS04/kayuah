part of 'activity_detail_screen.dart';

class _ZoneRingPainter extends CustomPainter {
  final double ratio;
  const _ZoneRingPainter(this.ratio);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 8;
    const stroke = 13.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = const Color(0xFFF3C6C6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    final sweep = (ratio.clamp(0.15, 0.95)) * math.pi * 2;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = const Color(0xFFC93B3B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ZoneRingPainter old) => old.ratio != ratio;
}

class _SpeedAreaChart extends StatelessWidget {
  final List<double> speeds;
  final List<double> elevations;
  final double avgSpeed;
  final double distanceKm;

  const _SpeedAreaChart({
    required this.speeds,
    required this.elevations,
    required this.avgSpeed,
    required this.distanceKm,
  });

  @override
  Widget build(BuildContext context) {
    final maxSpd = speeds.isEmpty
        ? 40.0
        : math.max(20.0, (speeds.reduce(math.max) / 10).ceil() * 10.0);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        SizedBox(
          height: 175,
          child: Row(
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var v = maxSpd; v >= 10; v -= maxSpd / 4)
                    Text(
                      v.toStringAsFixed(0),
                      style: TextStyle(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  Text(
                    'km/j',
                    style: TextStyle(
                      fontSize: 10,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _SpeedAreaPainter(
                    speeds: speeds,
                    elevations: elevations,
                    avgSpeed: avgSpeed,
                    maxSpeed: maxSpd,
                    gridColor: scheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 30),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('0 km', style: TextStyle(fontSize: 10)),
              Text(
                '${(distanceKm * 0.33).toStringAsFixed(0)} km',
                style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
              ),
              Text(
                '${(distanceKm * 0.66).toStringAsFixed(0)} km',
                style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
              ),
              Text(
                '${distanceKm.toStringAsFixed(1)} km',
                style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SpeedAreaPainter extends CustomPainter {
  final List<double> speeds;
  final List<double> elevations;
  final double avgSpeed;
  final double maxSpeed;
  final Color gridColor;

  const _SpeedAreaPainter({
    required this.speeds,
    required this.elevations,
    required this.avgSpeed,
    required this.maxSpeed,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (elevations.length >= 2) {
      final minE = elevations.reduce(math.min);
      final maxE = elevations.reduce(math.max);
      final rangeE = math.max(1.0, maxE - minE);
      final elevPath = Path()..moveTo(0, size.height);
      for (var i = 0; i < elevations.length; i++) {
        final x = size.width * i / (elevations.length - 1);
        final y = size.height - ((elevations[i] - minE) / rangeE) * size.height * 0.8;
        elevPath.lineTo(x, y);
      }
      elevPath
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(
        elevPath,
        Paint()..color = Colors.grey.withValues(alpha: 0.22),
      );
    }

    if (speeds.length < 2) return;
    final fill = Path()..moveTo(0, size.height);
    final line = Path();
    for (var i = 0; i < speeds.length; i++) {
      final x = size.width * i / (speeds.length - 1);
      final norm = (speeds[i] / maxSpeed).clamp(0.0, 1.0);
      final y = size.height - norm * size.height;
      fill.lineTo(x, y);
      i == 0 ? line.moveTo(x, y) : line.lineTo(x, y);
    }
    fill
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()..color = const Color(0xFF1572E8).withValues(alpha: 0.72),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = const Color(0xFF0D55B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    final avgY = size.height - (avgSpeed / maxSpeed).clamp(0.0, 1.0) * size.height;
    final dashPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.6)
      ..strokeWidth = 1.2;
    for (var x = 0.0; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, avgY), Offset(math.min(x + 4, size.width), avgY), dashPaint);
    }
  }

  @override
  bool shouldRepaint(_SpeedAreaPainter old) =>
      old.speeds != speeds || old.avgSpeed != avgSpeed;
}

class _ElevationAreaChart extends StatelessWidget {
  final List<double> elevations;
  final double distanceKm;

  const _ElevationAreaChart({
    required this.elevations,
    required this.distanceKm,
  });

  @override
  Widget build(BuildContext context) {
    final minE = elevations.isEmpty ? 0.0 : elevations.reduce(math.min);
    final maxE = elevations.isEmpty ? 20.0 : math.max(minE + 10, elevations.reduce(math.max));
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        SizedBox(
          height: 155,
          child: Row(
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(maxE.toStringAsFixed(0), style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant)),
                  Text(((minE + maxE) / 2).toStringAsFixed(0), style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant)),
                  Text(minE.toStringAsFixed(0), style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant)),
                  Text('m', style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant)),
                ],
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _ElevationAreaPainter(
                    elevations: elevations,
                    gridColor: scheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('0 km', style: TextStyle(fontSize: 10)),
              Text('${(distanceKm * 0.5).toStringAsFixed(0)} km', style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant)),
              Text('${distanceKm.toStringAsFixed(1)} km', style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ],
    );
  }
}

class _ElevationAreaPainter extends CustomPainter {
  final List<double> elevations;
  final Color gridColor;

  const _ElevationAreaPainter({
    required this.elevations,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    if (elevations.length < 2) return;
    final minE = elevations.reduce(math.min);
    final maxE = elevations.reduce(math.max);
    final range = (maxE - minE).abs() < 1 ? 1.0 : maxE - minE;

    final fill = Path()..moveTo(0, size.height);
    final line = Path();
    for (var i = 0; i < elevations.length; i++) {
      final x = size.width * i / (elevations.length - 1);
      final y = size.height - ((elevations[i] - minE) / range) * (size.height - 14) - 6;
      fill.lineTo(x, y);
      i == 0 ? line.moveTo(x, y) : line.lineTo(x, y);
    }
    fill
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = Colors.grey.withValues(alpha: 0.42));
    canvas.drawPath(
      line,
      Paint()
        ..color = Colors.grey.shade700
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(_ElevationAreaPainter old) => old.elevations != elevations;
}
