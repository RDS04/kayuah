part of 'record_screen.dart';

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
