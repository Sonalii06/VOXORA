import 'dart:typed_data';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../theme/voxora_colors.dart';

/// Page background: a faint dot grid that fades out down the page.
class DotBackdrop extends StatelessWidget {
  const DotBackdrop({super.key, required this.child, this.glow = false});

  final Widget child;

  /// Adds low red light at the top, for hero moments only.
  final bool glow;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: VoxoraColors.background,
    child: Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: _BackdropPainter(glow: glow)),
            ),
          ),
        ),
        child,
      ],
    ),
  );
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter({required this.glow});

  static const double _pitch = 20;

  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    if (glow) {
      canvas.drawRect(
        area,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0.7, -1.1),
            radius: 1.1,
            colors: [
              VoxoraColors.primaryDeep.withValues(alpha: 0.26),
              VoxoraColors.primaryDeep.withValues(alpha: 0),
            ],
          ).createShader(area),
      );
    }
    final points = <double>[
      for (var y = _pitch / 2; y < size.height; y += _pitch)
        for (var x = _pitch / 2; x < size.width; x += _pitch) ...[x, y],
    ];
    canvas.drawRawPoints(
      PointMode.points,
      Float32List.fromList(points),
      Paint()
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            VoxoraColors.dotOff,
            VoxoraColors.dotGrid.withValues(alpha: 0.35),
          ],
        ).createShader(area),
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.glow != glow;
}
