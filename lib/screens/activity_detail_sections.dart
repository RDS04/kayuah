part of 'activity_detail_screen.dart';

extension _ActivityDetailSections on _ActivityDetailScreenState {
  Widget _statsPanel(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final stats = _stats();
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          _statRow(context, stats.sublist(0, 3)),
          Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
          _statRow(context, stats.sublist(3, 6)),
        ],
      ),
    );
  }

  Widget _statRow(BuildContext context, List<_Stat> row) {
    final scheme = Theme.of(context).colorScheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < row.length; i++) ...[
            if (i > 0)
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: scheme.outlineVariant,
              ),
            Expanded(child: _statCell(context, row[i])),
          ],
        ],
      ),
    );
  }

  Widget _statCell(BuildContext context, _Stat stat) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final valueColor = stat.accent
        ? (dark ? AppColors.signOrangeSoft : AppColors.signOrange)
        : scheme.onSurface;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: RichText(
              maxLines: 1,
              text: TextSpan(
                children: [
                  TextSpan(
                    text: stat.value,
                    style: TextStyle(
                      color: valueColor,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (stat.unit.isNotEmpty)
                    TextSpan(
                      text: ' ${stat.unit}',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            stat.label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  List<_Stat> _stats() {
    final distance = _activity.distanceMeters;
    final energy = _activity.isVehicle
        ? _Stat(
            label: 'Estimasi BBM',
            value: formatDecimal(_activity.fuelLiters, digits: 2),
            unit: 'liter',
          )
        : _Stat(
            label: 'Kalori',
            value: formatNumber(
              _activity.caloriesForWeight(widget.settings.currentWeightKg),
            ),
            unit: 'kkal',
          );
    return [
      _Stat(
        label: 'Jarak',
        value: distance < 1000
            ? distance.toStringAsFixed(0)
            : formatDecimal(distance / 1000, digits: 2),
        unit: distance < 1000 ? 'm' : 'km',
        accent: true,
      ),
      _Stat(
        label: 'Waktu',
        value: _durationValue(_activity.durationSeconds),
        unit: _durationUnit(_activity.durationSeconds),
      ),
      _Stat(
        label: 'Kec. rata-rata',
        value: formatDecimal(_activity.avgSpeedKmh),
        unit: 'km/j',
      ),
      _Stat(
        label: 'Elevasi',
        value: _activity.elevationGainMeters.toStringAsFixed(0),
        unit: 'm',
      ),
      energy,
      _Stat(
        label: 'Kec. maks',
        value: formatDecimal(_activity.maxSpeedKmh),
        unit: 'km/j',
      ),
    ];
  }

  String _durationValue(int totalSeconds) {
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    if (h > 0) return '$h:${m.toString().padLeft(2, '0')}';
    return '$m';
  }

  String _durationUnit(int totalSeconds) =>
      totalSeconds >= 3600 ? 'jam' : 'menit';

  Widget _specRows(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rows = <(String, String)>[
      ('Pace', formatPace(_activity.paceSecondsPerKm)),
      ('Waktu berhenti', formatDuration(_activity.stoppedSeconds)),
      ('Durasi bergerak', formatDuration(_activity.durationSeconds)),
    ];
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 16,
                endIndent: 16,
                color: scheme.outlineVariant,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      rows[i].$1,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    rows[i].$2,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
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

  Widget _photoPanel(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: _photoContent(context),
        ),
      ),
    );
  }

  Widget _photoContent(BuildContext context) {
    if (_activity.hasPhoto && !_activity.hasSamplePhoto) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.file(
            File(_activity.photoPath!),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _photoPlaceholder(
              title: 'Foto tidak dapat dimuat',
              subtitle: 'Pilih foto lain dari galeri HP.',
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0x8C000000)],
                ),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(14, 26, 14, 12),
                child: Text(
                  'Foto aktivitas · ikut tampil di template Bagikan',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (_activity.hasSamplePhoto) {
      return _photoPlaceholder(
        title: 'Foto contoh',
        subtitle: 'Ganti dengan foto aslimu dari galeri HP.',
      );
    }
    return _photoPlaceholder(
      title: 'Belum ada foto aktivitas',
      subtitle: 'Tambahkan foto untuk melengkapi catatan ini.',
    );
  }

  Widget _photoPlaceholder({
    required String title,
    required String subtitle,
  }) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2B312C), Color(0xFF171B18)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.photo_camera_outlined,
              color: Colors.white.withValues(alpha: 0.55),
              size: 34,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.60),
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photoActions(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: _pickPhoto,
          style: _outlineStyle(context, accent: true),
          icon: const Icon(Icons.photo_library_outlined, size: 18),
          label: const Text('Pilih foto dari HP'),
        ),
        OutlinedButton.icon(
          onPressed: () => _savePhotoPath('sample'),
          style: _outlineStyle(context),
          icon: const Icon(Icons.image_outlined, size: 18),
          label: const Text('Foto contoh'),
        ),
        if (_activity.hasPhoto)
          TextButton.icon(
            onPressed: () => _savePhotoPath(null),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Hapus foto'),
          ),
      ],
    );
  }

  Widget _kudosShareRow(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _updateState(() => _kudosGiven = !_kudosGiven),
            style: OutlinedButton.styleFrom(
              foregroundColor:
                  _kudosGiven ? AppColors.signOrange : scheme.onSurface,
              side: BorderSide(
                color:
                    _kudosGiven ? AppColors.signOrange : scheme.outlineVariant,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            icon: Icon(
              _kudosGiven ? Icons.thumb_up : Icons.thumb_up_outlined,
              size: 18,
            ),
            label: Text(_kudosGiven ? 'Kudos terkirim' : 'Beri kudos'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            onPressed: _openShareStudio,
            style: _filledStyle(),
            icon: const Icon(Icons.share_outlined, size: 18),
            label: const Text('Bagikan'),
          ),
        ),
      ],
    );
  }

  ButtonStyle _filledStyle() {
    return FilledButton.styleFrom(
      backgroundColor: AppColors.signOrange,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
    );
  }

  ButtonStyle _outlineStyle(BuildContext context, {bool accent = false}) {
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton.styleFrom(
      foregroundColor: accent ? AppColors.signOrange : scheme.onSurface,
      side: BorderSide(
        color: accent ? AppColors.signOrange : scheme.outlineVariant,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
    );
  }
}
