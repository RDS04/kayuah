part of 'activity_detail_screen.dart';

extension _ActivityDetailInsights on _ActivityDetailScreenState {
  Widget _insightsSection(double effortRatio) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.signOrange.withValues(alpha: 0.14),
            AppColors.signOrange.withValues(alpha: 0.04),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dapatkan wawasan lebih cerdas untuk kemajuan lebih cepat.',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, height: 1.25),
          ),
          const SizedBox(height: 14),
          KayuhCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.insights, color: AppColors.signOrange, size: 18),
                    SizedBox(width: 6),
                    Text('Wawasan Kayuh', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Anda menempuh ${formatDistance(_activity.distanceMeters)} dengan kecepatan rata-rata '
                  '${formatSpeed(_activity.avgSpeedKmh)} dan puncak ${formatSpeed(_activity.maxSpeedKmh)}. '
                  'Intensitas ${(effortRatio * 100).round()}% membantu membangun daya tahan Anda.',
                  style: const TextStyle(height: 1.4, fontSize: 13.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: KayuhCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Zona Usaha', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
                      const SizedBox(height: 10),
                      Center(
                        child: SizedBox(
                          width: 92,
                          height: 92,
                          child: CustomPaint(
                            painter: _ZoneRingPainter(effortRatio),
                            child: Center(
                              child: Text(
                                '${(effortRatio * 100).round()}%',
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => _openFullScreenFlyover(_route),
                  child: KayuhCard(
                    padding: EdgeInsets.zero,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: SizedBox(
                        height: 134,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Container(
                              color: const Color(0xFF1A2A22),
                              child: CustomPaint(
                                painter: RoutePainter(
                                  points: _activity.points,
                                  color: AppColors.signOrange,
                                  strokeWidth: 4,
                                  showMarkers: false,
                                ),
                              ),
                            ),
                            const Positioned(
                              top: 10,
                              left: 12,
                              child: Text(
                                'Flyover 3D',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const Positioned(
                              bottom: 10,
                              right: 10,
                              child: CircleAvatar(
                                radius: 15,
                                backgroundColor: Colors.white,
                                child: Icon(Icons.play_arrow, color: AppColors.asphalt, size: 18),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _effortRow(ColorScheme scheme) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: scheme.surfaceContainerHighest,
        child: const Icon(Icons.speed, color: AppColors.asphalt),
      ),
      title: const Text('Seberapa berat aktivitas ini?', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
      subtitle: Text(
        _effortRating == null ? 'Tambahkan Usaha yang Dirasakan' : 'Skor usaha: $_effortRating / 10',
        style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
      ),
      trailing: FilledButton(
        onPressed: _pickEffortRating,
        style: FilledButton.styleFrom(backgroundColor: AppColors.asphalt),
        child: Text(_effortRating == null ? 'Nilai' : 'Ubah'),
      ),
    );
  }

  Widget _resultsSection(List<(int, int, double)> splits, ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Hasil', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _miniCount('Usaha Terbaik', '${splits.length}'),
              _miniCount('Segmen', '${math.max(1, splits.length)}'),
              _miniCount('Prestasi', _activity.distanceMeters >= 5000 ? '3' : '1'),
            ],
          ),
          const SizedBox(height: 12),
          if (splits.isEmpty)
            Text('Belum ada split penuh 1 km.', style: TextStyle(color: scheme.onSurfaceVariant))
          else
            ...splits.take(5).map(
                  (s) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.workspace_premium, color: Color(0xFFD48800)),
                    title: Text('Kilometer ${s.$1}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('1,00 km · ${formatDuration(s.$2)} · ${formatSpeed(s.$3)}'),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _speedSection(
    List<double> speeds,
    List<double> elevations,
    double distKm,
    int totalSeconds,
    ColorScheme scheme,
  ) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Kecepatan', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          _SpeedAreaChart(
            speeds: speeds,
            elevations: elevations,
            avgSpeed: _activity.avgSpeedKmh,
            distanceKm: distKm,
          ),
          const SizedBox(height: 14),
          _kvRow('Kecepatan Rata2', formatSpeed(_activity.avgSpeedKmh), scheme),
          _kvRow('Kecepatan Maks', formatSpeed(_activity.maxSpeedKmh), scheme),
          _kvRow('Waktu Bergerak', formatDuration(_activity.durationSeconds), scheme),
          _kvRow('Waktu Total', formatDuration(totalSeconds), scheme),
        ],
      ),
    );
  }

  Widget _elevationSection(List<double> elevations, double distKm, ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Elevasi', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          _ElevationAreaChart(elevations: elevations, distanceKm: distKm),
          const SizedBox(height: 14),
          _kvRow('Kenaikan Elevasi', '${_activity.elevationGainMeters.toStringAsFixed(0)} m', scheme),
          _kvRow('Elevasi Maks', '${_maxElevationMeters.toStringAsFixed(0)} m', scheme),
        ],
      ),
    );
  }
}
