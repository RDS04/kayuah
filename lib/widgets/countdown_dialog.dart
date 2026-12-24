import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/activity_mode.dart';
import '../theme/app_theme.dart';

/// Menampilkan hitung mundur 3 -> 2 -> 1 -> GO! sebelum perekaman dimulai.
/// Mengembalikan `true` bila selesai hingga GO!, atau `false` bila dibatalkan.
Future<bool> showRecordingCountdown(
  BuildContext context, {
  required ActivityMode mode,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.78),
    builder: (_) => _CountdownDialog(mode: mode),
  );
  return result == true;
}

class _CountdownDialog extends StatefulWidget {
  final ActivityMode mode;
  const _CountdownDialog({required this.mode});

  @override
  State<_CountdownDialog> createState() => _CountdownDialogState();
}

class _CountdownDialogState extends State<_CountdownDialog> {
  static const List<String> _steps = ['3', '2', '1', 'GO!'];
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scheduleNext();
  }

  void _scheduleNext() {
    final isGo = _index == _steps.length - 1;
    _timer = Timer(Duration(milliseconds: isGo ? 550 : 850), () {
      if (!mounted) return;
      if (isGo) {
        Navigator.of(context).pop(true);
      } else {
        setState(() => _index++);
        _scheduleNext();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = _steps[_index];
    final isGo = label == 'GO!';
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'SIAP ${widget.mode.label.toUpperCase()}',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.6,
              ),
            ),
            const SizedBox(height: 20),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Container(
                key: ValueKey(label),
                width: 156,
                height: 156,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isGo ? AppColors.forest : AppColors.signOrange,
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: (isGo ? AppColors.forest : AppColors.signOrange)
                          .withValues(alpha: 0.45),
                      blurRadius: 28,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isGo ? 52 : 74,
                    fontWeight: FontWeight.w900,
                    letterSpacing: isGo ? 1.5 : 0,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 26),
            TextButton(
              onPressed: () {
                _timer?.cancel();
                Navigator.of(context).pop(false);
              },
              child: const Text(
                'Batal',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
