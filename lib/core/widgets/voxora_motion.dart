import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';

/// Fades and lifts its child in once, slightly later for each [order].
class Reveal extends StatelessWidget {
  const Reveal({super.key, this.order = 0, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final total = 360 + order * 60;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(order * 60 / total, 1, curve: Curves.easeOutCubic),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Dips slightly while pressed, without affecting layout or gestures.
class PressScale extends StatefulWidget {
  const PressScale({super.key, this.enabled = true, required this.child});

  final bool enabled;
  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _isDown = false;

  void _set(bool value) {
    if (_isDown != value) setState(() => _isDown = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: widget.enabled ? (_) => _set(true) : null,
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _isDown && !MediaQuery.disableAnimationsOf(context) ? 0.98 : 1,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}

/// Short `+` marks where structural grid lines meet.
class CornerMarks extends StatelessWidget {
  const CornerMarks({
    super.key,
    required this.child,
    this.color = VoxoraColors.borderStrong,
  });

  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(foregroundPainter: _CornerPainter(color), child: child);
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4;
    for (final corner in [
      Offset.zero,
      size.topRight(Offset.zero),
      size.bottomLeft(Offset.zero),
      size.bottomRight(Offset.zero),
    ]) {
      canvas
        ..drawLine(corner.translate(-5, 0), corner.translate(5, 0), paint)
        ..drawLine(corner.translate(0, -5), corner.translate(0, 5), paint);
    }
  }

  @override
  bool shouldRepaint(_CornerPainter old) => old.color != color;
}
