part of 'record_screen.dart';

extension _RecordTopHud on _RecordScreenState {
  Widget _buildTopGuidanceCard(RecordingController c) {
    final isRec = c.state == RecordingState.recording;
    final isAutoPaused = c.isAutoPaused;
    final isPaused = c.state == RecordingState.paused || isAutoPaused;
    final headingDeg = (_activeHeading % 360).round();
    final dirLabel = _compassLabel(_activeHeading);
    final dirCapitalized = dirLabel.isEmpty
        ? 'Utara'
        : '${dirLabel[0].toUpperCase()}${dirLabel.substring(1)}';
    final acc = c.gpsAccuracyMeters;
    final arrowAngleRad = (_activeHeading + _mapRotation) * math.pi / 180;

    final primaryBg = isAutoPaused
        ? const Color(0xFF9A5B13)
        : const Color(0xFF0F6B4E);
    final secondaryBg = isAutoPaused
        ? const Color(0xFF7D480E)
        : const Color(0xFF0B533C);

    final mainHeadline = isAutoPaused
        ? 'Berhenti sementara'
        : (isRec ? 'Terus ke $dirCapitalized' : 'Arah $dirCapitalized');
    final subLabel = c.currentPosition == null
        ? 'Mencari sinyal GPS…'
        : isAutoPaused
            ? 'Bergerak lagi untuk melanjutkan'
            : isPaused
                ? 'Dijeda · ${c.mode.label}'
                : isRec
                    ? (c.mode == ActivityMode.lari ||
                            c.mode == ActivityMode.jalan)
                        ? '${c.mode.label} · ${formatPace(c.currentSpeedKmh > 0.3 ? 3600 / c.currentSpeedKmh : 0)}'
                        : '${c.mode.label} · ${formatSpeed(c.currentSpeedKmh)}'
                    : '${c.mode.label} · GPS${acc != null ? ' ±${acc.toStringAsFixed(0)}m' : ' siap'}';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primaryBg, secondaryBg],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.18),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: isAutoPaused
                  ? const Icon(
                      Icons.traffic_rounded,
                      color: Colors.white,
                      size: 24,
                    )
                  : Transform.rotate(
                      angle: arrowAngleRad,
                      child: const Icon(
                        Icons.navigation_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  mainHeadline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    letterSpacing: -0.2,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$headingDeg°',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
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
