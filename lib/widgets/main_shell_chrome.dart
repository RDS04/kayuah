part of '../main.dart';

class _TourStepData {
  final String title;
  final String description;
  final double xFraction;
  final bool isCenter;
  final IconData icon;

  const _TourStepData({
    required this.title,
    required this.description,
    required this.xFraction,
    required this.icon,
    this.isCenter = false,
  });
}

class _CoachTourOverlay extends StatelessWidget {
  final int step;
  final VoidCallback onNext;
  final VoidCallback? onPrev;
  final VoidCallback onSkip;

  const _CoachTourOverlay({
    required this.step,
    required this.onNext,
    required this.onPrev,
    required this.onSkip,
  });

  static const _steps = [
    _TourStepData(
      title: 'Beranda & Target Harian',
      description:
          'Pantau kalori, langkah, waktu aktif, prakiraan cuaca Padang, serta atur target berat badanmu di sini.',
      xFraction: 0.10,
      icon: Icons.home_outlined,
    ),
    _TourStepData(
      title: 'Tombol Rekam Rute',
      description:
          'Ketuk tombol sepeda oranye ini untuk merekam aktivitas (Sepeda, Lari, Jalan, Motor, Mobil). Perekaman tetap jalan di latar belakang hingga tombol Stop ditekan.',
      xFraction: 0.50,
      icon: Icons.directions_bike,
      isCenter: true,
    ),
    _TourStepData(
      title: 'Riwayat & Studio Bagikan',
      description:
          'Lihat seluruh aktivitas tersimpan di akunmu, putar ulang rute, grafik elevasi, dan bagikan kartu PNG.',
      xFraction: 0.30,
      icon: Icons.sort,
    ),
    _TourStepData(
      title: 'Cari Lokasi & Peta',
      description:
          'Cari nama jalan, kelurahan, atau kota mana saja langsung dari peta OpenStreetMap dan kelola area favoritmu.',
      xFraction: 0.70,
      icon: Icons.map_outlined,
    ),
    _TourStepData(
      title: 'Profil, Rekor & ESP32-S3',
      description:
          'Cek rekor pribadi, sambungkan sensor ESP32-S3 lewat Bluetooth BLE, atur Live Tracking, atau keluar akun.',
      xFraction: 0.90,
      icon: Icons.person_outline,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final data = _steps[step.clamp(0, _steps.length - 1)];
    final scheme = Theme.of(context).colorScheme;
    final media = MediaQuery.of(context);
    final bottomInset = media.padding.bottom;
    final width = media.size.width;
    final height = media.size.height;

    final targetX = width * data.xFraction;
    final targetY = height - bottomInset - (data.isCenter ? 47.0 : 34.0);
    final radius = data.isCenter ? 38.0 : 30.0;
    final isLast = step == _steps.length - 1;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () {},
              child: CustomPaint(
                painter: _SpotlightPainter(
                  center: Offset(targetX, targetY),
                  radius: radius,
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: bottomInset + 96,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.signOrange,
                      width: 1.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.28),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.signOrange.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              data.icon,
                              color: AppColors.signOrange,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'FITUR ${step + 1} DARI ${_steps.length}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.1,
                                    color: AppColors.signOrange,
                                  ),
                                ),
                                Text(
                                  data.title,
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: onSkip,
                            child: const Text('Lewati'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        data.description,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Row(
                            children: List.generate(
                              _steps.length,
                              (i) => AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin: const EdgeInsets.only(right: 5),
                                width: i == step ? 18 : 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: i == step
                                      ? AppColors.signOrange
                                      : scheme.outlineVariant,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (onPrev != null)
                            TextButton(
                              onPressed: onPrev,
                              child: const Text('Kembali'),
                            ),
                          const SizedBox(width: 6),
                          FilledButton(
                            onPressed: onNext,
                            child: Text(isLast ? 'Selesai' : 'Lanjut'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 12,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _DownArrowPainter(
                      xCenter: (targetX - 16).clamp(24.0, width - 56.0),
                      fillColor: scheme.surface,
                      borderColor: AppColors.signOrange,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  final Offset center;
  final double radius;

  const _SpotlightPainter({
    required this.center,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Offset.zero & size);
    final hole = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    final masked = Path.combine(PathOperation.difference, full, hole);

    canvas.drawPath(
      masked,
      Paint()..color = Colors.black.withValues(alpha: 0.65),
    );

    canvas.drawCircle(
      center,
      radius + 3,
      Paint()
        ..color = AppColors.signOrange
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter oldDelegate) =>
      oldDelegate.center != center || oldDelegate.radius != radius;
}

class _DownArrowPainter extends CustomPainter {
  final double xCenter;
  final Color fillColor;
  final Color borderColor;

  const _DownArrowPainter({
    required this.xCenter,
    required this.fillColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(xCenter - 10, 0)
      ..lineTo(xCenter, size.height)
      ..lineTo(xCenter + 10, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawLine(
      Offset(xCenter - 10, 0),
      Offset(xCenter, size.height),
      Paint()
        ..color = borderColor
        ..strokeWidth = 1.8,
    );
    canvas.drawLine(
      Offset(xCenter, size.height),
      Offset(xCenter + 10, 0),
      Paint()
        ..color = borderColor
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(_DownArrowPainter oldDelegate) =>
      oldDelegate.xCenter != xCenter;
}

class _KayuhBottomBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _KayuhBottomBar({
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = dark ? scheme.surface : Colors.white;
    final inactiveColor = scheme.onSurfaceVariant;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          top: BorderSide(
            color: scheme.outline,
            width: 1.4,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.28 : 0.08),
            blurRadius: 6,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _NavBarItem(
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_outlined,
                      label: 'Beranda',
                      selected: selectedIndex == 0,
                      inactiveColor: inactiveColor,
                      onTap: () => onSelected(0),
                    ),
                  ),
                  Expanded(
                    child: _NavBarItem(
                      icon: Icons.sort,
                      activeIcon: Icons.sort,
                      label: 'Riwayat',
                      selected: selectedIndex == 2,
                      inactiveColor: inactiveColor,
                      onTap: () => onSelected(2),
                    ),
                  ),
                  const SizedBox(width: 76),
                  Expanded(
                    child: _NavBarItem(
                      icon: Icons.map_outlined,
                      activeIcon: Icons.map_outlined,
                      label: 'Peta',
                      selected: selectedIndex == 3,
                      inactiveColor: inactiveColor,
                      onTap: () => onSelected(3),
                    ),
                  ),
                  Expanded(
                    child: _NavBarItem(
                      icon: Icons.person_outline,
                      activeIcon: Icons.person_outline,
                      label: 'Profil',
                      selected: selectedIndex == 4,
                      inactiveColor: inactiveColor,
                      onTap: () => onSelected(4),
                    ),
                  ),
                ],
              ),
              Positioned(
                top: -10,
                child: Material(
                  color: AppColors.signOrange,
                  shape: const CircleBorder(),
                  elevation: selectedIndex == 1 ? 8 : 5,
                  shadowColor: AppColors.signOrange.withValues(alpha: 0.45),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => onSelected(1),
                    child: Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selectedIndex == 1
                              ? Colors.white.withValues(alpha: 0.85)
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.directions_bike,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.signOrange : inactiveColor;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? activeIcon : icon,
              color: color,
              size: 25,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
