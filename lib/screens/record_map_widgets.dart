part of 'record_screen.dart';

extension _RecordTopHud on _RecordScreenState {
  Widget _buildTopGuidanceCard(RecordingController c) {
    final isRec = c.state == RecordingState.recording;
    final isPaused = c.state == RecordingState.paused || c.isAutoPaused;
    final accent = isRec
        ? AppColors.signOrangeSoft
        : (isPaused ? const Color(0xFFF5B041) : const Color(0xFF39C16C));
    final pos = c.currentPosition;
    final acc = c.gpsAccuracyMeters;
    final headingDeg = (_activeHeading % 360).round();
    final dirLabel = _compassLabel(_activeHeading);
    final dirCapitalized = dirLabel.isEmpty
        ? ''
        : '${dirLabel[0].toUpperCase()}${dirLabel.substring(1)}';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF141816).withValues(alpha: 0.94),
            const Color(0xFF1C231F).withValues(alpha: 0.92),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent.withValues(alpha: isRec ? 0.42 : 0.24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accent.withValues(alpha: 0.35)),
            ),
            child: Icon(
              c.isAutoPaused ? Icons.traffic_outlined : _iconForMode(c.mode),
              color: accent,
              size: 20,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _guidanceTitle.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    if (acc != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '±${acc.toStringAsFixed(0)}m',
                          style: TextStyle(
                            color: acc <= 20
                                ? const Color(0xFF4BE084)
                                : Colors.white70,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Icon(
                      Icons.explore_outlined,
                      size: 13,
                      color: Colors.white.withValues(alpha: 0.65),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$dirCapitalized · $headingDeg°',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        pos == null
                            ? 'Menunggu GPS…'
                            : '${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.62),
                          fontSize: 11,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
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
}

class _MapCircleButton extends StatelessWidget {
  final Widget child;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  const _MapCircleButton({
    required this.child,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: CircleBorder(
          side: BorderSide(
            color: active
                ? AppColors.signOrange
                : Colors.black.withValues(alpha: 0.12),
            width: active ? 1.8 : 1,
          ),
        ),
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.2),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

class _CompassDial extends StatelessWidget {
  final double rotationDeg;
  final bool compassActive;
  final VoidCallback onTap;

  const _CompassDial({
    required this.rotationDeg,
    required this.compassActive,
    required this.onTap,
  });

  String get _cardinalLabel {
    final normalized = ((-rotationDeg % 360) + 360) % 360;
    if (normalized < 45 || normalized >= 315) return 'N';
    if (normalized < 135) return 'E';
    if (normalized < 225) return 'S';
    return 'W';
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: compassActive ? 'Kompas aktif (ketuk untuk kunci utara)' : 'Aktifkan mode kompas',
      child: Material(
        color: Colors.white,
        shape: CircleBorder(
          side: BorderSide(
            color: compassActive
                ? AppColors.signOrange
                : Colors.black.withValues(alpha: 0.12),
            width: compassActive ? 1.8 : 1,
          ),
        ),
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.22),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.rotate(
                  angle: rotationDeg * math.pi / 180,
                  child: CustomPaint(
                    size: const Size(48, 48),
                    painter: _CompassTickPainter(),
                  ),
                ),
                Text(
                  _cardinalLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppColors.asphalt,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompassTickPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 4;
    final tickPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.25)
      ..strokeWidth = 1.2;

    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      final inner = i % 3 == 0 ? r - 4 : r - 2.5;
      canvas.drawLine(
        center + Offset(math.cos(a) * inner, math.sin(a) * inner),
        center + Offset(math.cos(a) * r, math.sin(a) * r),
        tickPaint,
      );
    }

    // Jarum penunjuk utara berwarna merah/oranye di atas.
    final needle = Path()
      ..moveTo(center.dx, center.dy - r + 1)
      ..lineTo(center.dx - 4, center.dy - r + 8)
      ..lineTo(center.dx + 4, center.dy - r + 8)
      ..close();
    canvas.drawPath(needle, Paint()..color = AppColors.signOrange);
  }

  @override
  bool shouldRepaint(_CompassTickPainter oldDelegate) => false;
}

class _DirectionalConePainter extends CustomPainter {
  const _DirectionalConePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final cone = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(center.dx - 16, 4)
      ..quadraticBezierTo(center.dx, -2, center.dx + 16, 4)
      ..close();

    canvas.drawPath(
      cone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            const Color(0xFF1E6BF1).withValues(alpha: 0.45),
            const Color(0xFF1E6BF1).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height / 2)),
    );
  }

  @override
  bool shouldRepaint(_DirectionalConePainter oldDelegate) => false;
}
