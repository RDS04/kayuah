part of 'auth_screen.dart';

class _AuthBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final blobPath = Path()
      ..moveTo(size.width * 0.22, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.28)
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * 0.36,
        size.width * 0.48,
        size.height * 0.33,
      )
      ..quadraticBezierTo(
        size.width * 0.14,
        size.height * 0.30,
        size.width * 0.12,
        size.height * 0.16,
      )
      ..quadraticBezierTo(
        size.width * 0.11,
        size.height * 0.06,
        size.width * 0.22,
        0,
      )
      ..close();

    canvas.drawPath(
      blobPath,
      Paint()..color = const Color(0xFFFBE9DD),
    );

    final wmColor = Colors.black.withValues(alpha: 0.045);
    drawBicycle(
      canvas,
      Rect.fromLTWH(size.width * 0.25, size.height * 0.42, 220, 110),
      color: wmColor,
      frameColor: wmColor,
      strokeWidth: 4,
    );
    drawBicycle(
      canvas,
      Rect.fromLTWH(-40, size.height * 0.72, 210, 105),
      color: wmColor,
      frameColor: wmColor,
      strokeWidth: 4,
    );
  }

  @override
  bool shouldRepaint(_AuthBackdropPainter oldDelegate) => false;
}

class _GoogleGLogoPainter extends CustomPainter {
  const _GoogleGLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.42;
    final stroke = size.width * 0.19;
    final rect = Rect.fromCircle(center: center, radius: r);

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Merah (atas)
    canvas.drawArc(rect, -2.55, 1.95, false, arcPaint(const Color(0xFFEA4335)));
    // Kuning (kiri)
    canvas.drawArc(rect, 2.55, 1.18, false, arcPaint(const Color(0xFFFBBC05)));
    // Hijau (bawah)
    canvas.drawArc(rect, 0.72, 1.83, false, arcPaint(const Color(0xFF34A853)));
    // Biru (kanan bawah + palang G)
    canvas.drawArc(rect, -0.10, 0.85, false, arcPaint(const Color(0xFF4285F4)));
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(center.dx + r + stroke * 0.35, center.dy),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt,
    );
  }

  @override
  bool shouldRepaint(_GoogleGLogoPainter oldDelegate) => false;
}

class _RouteArcPainter extends CustomPainter {
  const _RouteArcPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(10, size.height * 0.68);
    final end = Offset(size.width - 12, size.height * 0.68);
    final ctrl = Offset(size.width / 2, -size.height * 0.15);

    const dots = 15;
    final dotPaint = Paint()..color = _orange;
    for (var i = 1; i < dots; i++) {
      final t = i / dots;
      final omt = 1 - t;
      final x = omt * omt * start.dx + 2 * omt * t * ctrl.dx + t * t * end.dx;
      final y = omt * omt * start.dy + 2 * omt * t * ctrl.dy + t * t * end.dy;
      canvas.drawCircle(Offset(x, y), 2.1, dotPaint);
    }

    canvas.drawCircle(start, 4.5, Paint()..color = _forest);

    const d = 6.0;
    final diamond = Path()
      ..moveTo(end.dx, end.dy - d)
      ..lineTo(end.dx + d, end.dy)
      ..lineTo(end.dx, end.dy + d)
      ..lineTo(end.dx - d, end.dy)
      ..close();
    canvas.drawPath(diamond, Paint()..color = _orange);
  }

  @override
  bool shouldRepaint(_RouteArcPainter oldDelegate) => false;
}
