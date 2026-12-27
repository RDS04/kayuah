part of 'home_screen.dart';

extension _HomeSecondaryCards on HomeScreenState {
  Widget _weatherCard() {
    final weather = _weather;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF13222E),
            Color(0xFF1D3546),
            Color(0xFF28475C),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF13222E).withValues(alpha: 0.24),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${(weather?.locationName ?? 'LOKASI SAAT INI').toUpperCase()} · CUACA SAAT INI',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Prakiraan sebelum berangkat',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang cuaca',
                onPressed: _weatherLoading ? null : _loadWeather,
                icon: _weatherLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.refresh, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_weatherLoading && weather == null)
            const Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 12),
                Text(
                  'Memuat cuaca Padang…',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            )
          else if (weather == null)
            Text(
              _weatherError ?? 'Cuaca belum tersedia.',
              style: const TextStyle(color: Colors.white70, height: 1.4),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${formatDecimal(weather.temperatureC)}°C',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.0,
                          height: 1.0,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${weather.conditionLabel} · Terasa ${formatDecimal(weather.apparentTemperatureC)}°C',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    _weatherIcon(weather.weatherCode),
                    size: 36,
                    color: AppColors.signOrangeSoft,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  _weatherStat(
                    Icons.umbrella_outlined,
                    'Hujan',
                    '${weather.rainChancePercent}%',
                  ),
                  _weatherStat(
                    Icons.air,
                    'Angin',
                    '${formatDecimal(weather.windKmh)} km/j',
                  ),
                  _weatherStat(
                    Icons.water_drop_outlined,
                    'Lembap',
                    '${weather.humidityPercent}%',
                  ),
                  _weatherStat(
                    Icons.wb_sunny_outlined,
                    'UV',
                    formatDecimal(weather.uvIndex),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final hour in weather.hourly)
                    Container(
                      width: 72,
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${hour.time.hour.toString().padLeft(2, '0')}.00',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Icon(
                            _weatherIcon(hour.weatherCode),
                            color: AppColors.signOrangeSoft,
                            size: 20,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${formatDecimal(hour.temperatureC)}°',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '${hour.rainChancePercent}%',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border: const Border(
                  left: BorderSide(color: AppColors.signOrange, width: 3.5),
                ),
              ),
              child: Text(
                weather.adviceFor(widget.mode),
                style: const TextStyle(
                  color: Colors.white,
                  height: 1.38,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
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
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppColors.signOrangeSoft, size: 17),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 12.5,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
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

      // Progres aktif dimulai tepat dari depan ikon, memutar penuh ke belakang ikon
      final frac = fractions[i].clamp(0.0, 1.0);
      final midW = w - stroke;
      final midH = h - stroke;
      final r = midH / 2;
      final straightHalf = math.max(0.0, midW / 2 - r);
      if (frac > 0.005) {
        final trackPath = Path()
          ..moveTo(0, -r)
          ..lineTo(straightHalf, -r)
          ..arcTo(
            Rect.fromCircle(center: Offset(straightHalf, 0), radius: r),
            -math.pi / 2,
            math.pi,
            false,
          )
          ..lineTo(-straightHalf, r)
          ..arcTo(
            Rect.fromCircle(center: Offset(-straightHalf, 0), radius: r),
            math.pi / 2,
            math.pi,
            false,
          )
          ..lineTo(0, -r);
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

      // Lencana kapsul ikon tepat di tengah atas masing-masing lintasan
      const icons = [
        Icons.local_fire_department,
        Icons.directions_run,
        Icons.access_time_filled,
      ];
      final badgeCenter = Offset(0, -midH / 2);
      final badgeRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: badgeCenter, width: 24, height: stroke),
        const Radius.circular(stroke / 2),
      );
      canvas.drawRRect(badgeRect, Paint()..color = colors[i]);

      final icon = icons[i];
      final tp = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
            fontSize: 12.5,
            fontFamily: icon.fontFamily,
            package: icon.fontPackage,
            color: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(badgeCenter.dx, badgeCenter.dy);
      canvas.rotate(0.72);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();

      w -= (stroke + gap) * 2;
      h -= (stroke + gap) * 2;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_HealthStadiumRingsPainter old) =>
      old.fractions != fractions || old.colors != colors;
}
