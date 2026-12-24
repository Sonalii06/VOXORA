import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/voxora_colors.dart';

Duration _entrance(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 900);

/// Progress or score drawn as a row of blocks that light up in turn.
///
/// Decorative: always show the value as text beside it.
class DotMeter extends StatelessWidget {
  const DotMeter({
    super.key,
    required this.value,
    this.height = 8,
    this.color = VoxoraColors.primary,
    this.segments,
  });

  /// From 0 to 1.
  final double value;
  final double height;
  final Color color;

  /// Fixed number of blocks, or `null` to fill the width with small ones.
  final int? segments;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
      duration: _entrance(context),
      curve: Curves.easeOutCubic,
      builder: (context, lit, _) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _MeterPainter(lit, color, segments)),
      ),
    ),
  );
}

class _MeterPainter extends CustomPainter {
  const _MeterPainter(this.value, this.color, this.segments);

  static const double _gap = 3;

  final double value;
  final Color color;
  final int? segments;

  @override
  void paint(Canvas canvas, Size size) {
    final count = math.max(1, segments ?? (size.width / 7).floor());
    final width = (size.width - _gap * (count - 1)) / count;
    final lit = value == 0 ? 0 : math.max(1, (value * count).round());
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      paint.color = i < lit ? color : VoxoraColors.dotOff;
      canvas.drawRect(
        Rect.fromLTWH(i * (width + _gap), 0, width, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_MeterPainter old) =>
      old.value != value || old.color != color || old.segments != segments;
}

/// Ring of dots lit in proportion to [value], around [child].
class DotDial extends StatelessWidget {
  const DotDial({
    super.key,
    required this.value,
    required this.child,
    this.size = 168,
    this.color = VoxoraColors.primary,
  });

  /// From 0 to 1, or `null` when there is nothing to show yet.
  final double? value;
  final Widget child;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: (value ?? 0).clamp(0, 1).toDouble()),
      duration: _entrance(context),
      curve: Curves.easeOutCubic,
      builder: (context, lit, child) =>
          CustomPaint(painter: _DialPainter(lit, color), child: child),
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(size * 0.17),
          child: FittedBox(fit: BoxFit.scaleDown, child: child),
        ),
      ),
    ),
  );
}

class _DialPainter extends CustomPainter {
  const _DialPainter(this.value, this.color);

  static const int _dots = 60;

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint();
    final lit = (value * _dots).round();
    for (var ring = 0; ring < 2; ring++) {
      final radius = size.shortestSide / 2 - 4 - ring * 9;
      for (var i = 0; i < _dots; i++) {
        final angle = -math.pi / 2 + i * 2 * math.pi / _dots;
        final isLit = i < lit;
        paint.color = !isLit
            ? VoxoraColors.dotOff
            : ring == 0
            ? color
            : color.withValues(alpha: 0.4);
        canvas.drawCircle(
          center + Offset(math.cos(angle), math.sin(angle)) * radius,
          isLit ? 2.6 - ring * 0.6 : 1.4,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.value != value || old.color != color;
}

/// Three dots that light in turn while something is working.
class DotLoader extends StatefulWidget {
  const DotLoader({super.key, this.color = VoxoraColors.primary, this.dot = 8});

  final Color color;
  final double dot;

  @override
  State<DotLoader> createState() => _DotLoaderState();
}

class _DotLoaderState extends State<DotLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AnimatedBuilder(
      animation: _loop,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 5; i++)
            Container(
              width: widget.dot,
              height: widget.dot,
              margin: EdgeInsets.symmetric(horizontal: widget.dot * 0.3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color.lerp(
                  VoxoraColors.dotOff,
                  widget.color,
                  math.max(0, math.sin((_loop.value - i * 0.12) * 2 * math.pi)),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
