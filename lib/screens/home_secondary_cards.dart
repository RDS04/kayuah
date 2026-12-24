part of 'home_screen.dart';

extension _HomeSecondaryCards on HomeScreenState {
  Widget _weatherCard() {
    final scheme = Theme.of(context).colorScheme;
    final weather = _weather;
    return KayuhCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: SectionTitle(
                  title: 'Cuaca Padang sebelum berangkat',
                  subtitle: 'Open-Meteo Â· butuh internet',
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang cuaca',
                onPressed: _weatherLoading ? null : _loadWeather,
                icon: _weatherLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_weatherLoading && weather == null)
            const Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 12),
                Text('Memuat cuaca Padangâ€¦'),
              ],
            )
          else if (weather == null)
            Text(
              _weatherError ?? 'Cuaca belum tersedia.',
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _weatherIcon(weather.weatherCode),
                  size: 46,
                  color: AppColors.signOrange,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${formatDecimal(weather.temperatureC)}Â°C Â· ${weather.conditionLabel}',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Terasa ${formatDecimal(weather.apparentTemperatureC)}Â°C',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 16,
              runSpacing: 10,
              children: [
                _weatherStat(
                  Icons.umbrella_outlined,
                  'Peluang hujan',
                  '${weather.rainChancePercent}%',
                ),
                _weatherStat(
                  Icons.air,
                  'Angin',
                  '${formatDecimal(weather.windKmh)} km/j',
                ),
                _weatherStat(
                  Icons.water_drop_outlined,
                  'Kelembapan',
                  '${weather.humidityPercent}%',
                ),
                _weatherStat(
                  Icons.wb_sunny_outlined,
                  'UV',
                  formatDecimal(weather.uvIndex),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final hour in weather.hourly)
                    Container(
                      width: 76,
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${hour.time.hour.toString().padLeft(2, '0')}.00',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 5),
                          Icon(
                            _weatherIcon(hour.weatherCode),
                            color: AppColors.signOrange,
                            size: 21,
                          ),
                          const SizedBox(height: 5),
                          Text('${formatDecimal(hour.temperatureC)}Â°C'),
                          Text(
                            'Hujan ${hour.rainChancePercent}%',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.forest.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.forest.withValues(alpha: 0.28)),
              ),
              child: Text(
                weather.adviceFor(widget.mode),
                style: const TextStyle(height: 1.4, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _weatherIcon(int code) {
    if (code == 0 || code == 1) return Icons.wb_sunny_outlined;
    if (code == 2 || code == 3) return Icons.cloud_outlined;
    if (code >= 95) return Icons.thunderstorm_outlined;
    if (code >= 51) return Icons.umbrella_outlined;
    return Icons.cloud_queue_outlined;
  }

  Widget _weatherStat(IconData icon, String label, String value) {
    return SizedBox(
      width: 138,
      child: Row(
        children: [
          Icon(icon, color: AppColors.river, size: 20),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
              ],
            ),
          ),
        ],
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

class _HealthStadiumRingsPainter extends CustomPainter {
  final List<double> fractions;
  final List<Color> colors;

  const _HealthStadiumRingsPainter({
    required this.fractions,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.72); // Miring -41 derajat seperti lintasan stadion

    const stroke = 17.0;
    const gap = 5.5;
    var w = size.width * 0.88;
    var h = size.height * 0.62;

    for (var i = 0; i < fractions.length; i++) {
      final outer = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        Radius.circular(h / 2),
      );
      final innerW = math.max(8.0, w - stroke * 2);
      final innerH = math.max(8.0, h - stroke * 2);
      final inner = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: innerW, height: innerH),
        Radius.circular(innerH / 2),
      );

      final bandPath = Path.combine(
        PathOperation.difference,
        Path()..addRRect(outer),
        Path()..addRRect(inner),
      );

      // Latar belakang lintasan pastel + garis-garis tipis seperti desain Kesehatan
      canvas.drawPath(
        bandPath,
        Paint()..color = colors[i].withValues(alpha: 0.08),
      );
      canvas.save();
      canvas.clipPath(bandPath);
      final stripePaint = Paint()
        ..color = colors[i].withValues(alpha: 0.25)
        ..strokeWidth = 1.6;
      for (var x = -w; x <= w; x += 6.5) {
        canvas.drawLine(Offset(x, -h), Offset(x, h), stripePaint);
      }
      canvas.restore();

      // Progres aktif
      final frac = fractions[i].clamp(0.0, 1.0);
      if (frac > 0.01) {
        final midW = w - stroke;
        final midH = h - stroke;
        final trackPath = Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: midW, height: midH),
              Radius.circular(midH / 2),
            ),
          );
        for (final metric in trackPath.computeMetrics()) {
          final extract = metric.extractPath(0, metric.length * frac);
          canvas.drawPath(
            extract,
            Paint()
              ..color = colors[i]
              ..style = PaintingStyle.stroke
              ..strokeWidth = stroke
              ..strokeCap = StrokeCap.round,
          );
        }
      }

      w -= (stroke + gap) * 2;
      h -= (stroke + gap) * 2;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_HealthStadiumRingsPainter old) =>
      old.fractions != fractions || old.colors != colors;
}
