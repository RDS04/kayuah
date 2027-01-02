part of 'record_screen.dart';

extension _RecordFullscreenControls on _RecordScreenState {
  Widget _buildFullscreenBottomBar(RecordingController c) {
    final canStart = c.state == RecordingState.idle;
    final canResume =
        c.state == RecordingState.paused || c.state == RecordingState.autoPaused;
    final canPause = c.state == RecordingState.recording;

    return Positioned(
      left: 12,
      right: 12,
      bottom: 14,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: const Color(0xFF141916).withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.12),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IntrinsicHeight(
              child: Row(
                children: [
                  _miniMetric(
                    'JARAK',
                    formatDistance(c.distanceMeters),
                    highlight: true,
                  ),
                  VerticalDivider(
                    width: 1,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                  _miniMetric('WAKTU', formatDuration(c.elapsedSeconds)),
                  VerticalDivider(
                    width: 1,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                  if (c.mode == ActivityMode.lari ||
                      c.mode == ActivityMode.jalan)
                    _miniMetric(
                      'PACE',
                      formatPace(
                        c.currentSpeedKmh > 0.3
                            ? 3600 / c.currentSpeedKmh
                            : 0,
                      ),
                    )
                  else
                    _miniMetric(
                      'KECEPATAN',
                      formatSpeed(c.currentSpeedKmh),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: canStart
                        ? _startWithCountdown
                        : (canResume ? c.resume : null),
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          canResume ? AppColors.forest : AppColors.signOrange,
                      disabledBackgroundColor:
                          Colors.white.withValues(alpha: 0.10),
                      disabledForegroundColor: Colors.white38,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow, size: 19),
                    label: Text(
                      canResume ? 'Lanjut' : 'Mulai',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: canPause ? c.pause : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      disabledForegroundColor: Colors.white38,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      side: BorderSide(
                        color: canPause
                            ? AppColors.signOrangeSoft
                            : Colors.white.withValues(alpha: 0.16),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    icon: const Icon(Icons.pause, size: 18),
                    label: const Text(
                      'Jeda',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _HoldToFinishButton(
                    enabled: c.isActive,
                    onCompleted: _finishImmediately,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniMetric(String label, String value, {bool highlight = false}) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: Colors.white60,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: highlight ? AppColors.signOrangeSoft : Colors.white,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _HoldToFinishButton extends StatefulWidget {
  final bool enabled;
  final VoidCallback onCompleted;

  const _HoldToFinishButton({
    required this.enabled,
    required this.onCompleted,
  });

  @override
  State<_HoldToFinishButton> createState() => _HoldToFinishButtonState();
}

class _HoldToFinishButtonState extends State<_HoldToFinishButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _holdController;
  bool _triggered = false;

  @override
  void initState() {
    super.initState();
    _holdController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_triggered) {
          _triggered = true;
          widget.onCompleted();
        }
      });
  }

  @override
  void dispose() {
    _holdController.dispose();
    super.dispose();
  }

  void _startHold() {
    if (!widget.enabled) return;
    _triggered = false;
    _holdController.forward(from: _holdController.value);
  }

  void _cancelHold() {
    if (_holdController.status != AnimationStatus.completed) {
      _holdController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    return GestureDetector(
      onTapDown: enabled ? (_) => _startHold() : null,
      onTapUp: enabled ? (_) => _cancelHold() : null,
      onTapCancel: enabled ? _cancelHold : null,
      child: AnimatedBuilder(
        animation: _holdController,
        builder: (context, child) {
          return CustomPaint(
            painter: _HoldBorderPainter(
              progress: _holdController.value,
              color: AppColors.signOrange,
            ),
            child: child,
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          margin: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: enabled
                ? AppColors.asphalt
                : AppColors.asphalt.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.stop, color: Colors.white, size: 17),
              SizedBox(width: 4),
              Text(
                'Selesaikan',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HoldBorderPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _HoldBorderPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(1.5),
      Radius.circular(size.height / 2),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    for (final metric in path.computeMetrics()) {
      final extract = metric.extractPath(0, metric.length * progress.clamp(0.0, 1.0));
      canvas.drawPath(extract, paint);
    }
  }

  @override
  bool shouldRepaint(_HoldBorderPainter old) =>
      old.progress != progress || old.color != color;
}
