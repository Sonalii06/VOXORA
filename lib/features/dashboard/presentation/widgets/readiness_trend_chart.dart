import 'package:material_ui/material_ui.dart';

import '../../../../core/services/interview_models.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';

/// Minimal dark readiness trend chart rendered directly with [CustomPainter].
///
/// Follows Raycast-inspired restraint: hairline horizontal gridlines,
/// solid coral stroke, subtle flat area tint, and tabular monospace labels.
class ReadinessTrendChart extends StatelessWidget {
  const ReadinessTrendChart({
    super.key,
    required this.points,
    this.height = 152,
    this.fullScale = false,
  });

  final List<ReadinessTrendPoint> points;
  final double height;

  /// Plots 0–100 instead of the zoomed 60–100 range, so low scores stay legible.
  final bool fullScale;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Complete at least 2 sessions to plot your trend.',
            style: VoxoraTypography.bodySmall,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _ReadinessTrendPainter(points: points, fullScale: fullScale),
      ),
    );
  }
}

class _ReadinessTrendPainter extends CustomPainter {
  _ReadinessTrendPainter({required this.points, required this.fullScale});

  final List<ReadinessTrendPoint> points;
  final bool fullScale;

  static const double _leftInset = 32;
  static const double _rightInset = 10;
  static const double _topInset = 12;
  static const double _bottomInset = 24;

  List<int> get _yTicks => fullScale ? const [0, 50, 100] : const [60, 80, 100];
  double get _minY => fullScale ? 0 : 55;
  static const double _maxY = 102;

  @override
  void paint(Canvas canvas, Size size) {
    final plotWidth = (size.width - _leftInset - _rightInset).clamp(1.0, double.infinity);
    final plotHeight = (size.height - _topInset - _bottomInset).clamp(1.0, double.infinity);
    final plotBottom = _topInset + plotHeight;

    final gridPaint = Paint()
      ..color = VoxoraColors.border
      ..strokeWidth = 1;

    // Draw horizontal hairline reference lines and monospace Y labels.
    for (final tick in _yTicks) {
      final t = (tick - _minY) / (_maxY - _minY);
      final y = plotBottom - (t * plotHeight);

      canvas.drawLine(
        Offset(_leftInset, y),
        Offset(_leftInset + plotWidth, y),
        gridPaint,
      );

      final labelPainter = TextPainter(
        text: TextSpan(
          text: '$tick',
          style: VoxoraTypography.monoSmall.copyWith(fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      labelPainter.paint(
        canvas,
        Offset(_leftInset - labelPainter.width - 8, y - labelPainter.height / 2),
      );
    }

    // Compute pixel positions for each point.
    final stepX = plotWidth / (points.length - 1);
    final coords = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final clamped = points[i].score.clamp(_minY, _maxY);
      final t = (clamped - _minY) / (_maxY - _minY);
      final x = _leftInset + i * stepX;
      final y = plotBottom - (t * plotHeight);
      coords.add(Offset(x, y));
    }

    // Subtle flat coral fill under the line (no neon gradient).
    final areaPath = Path()..moveTo(coords.first.dx, plotBottom);
    for (final point in coords) {
      areaPath.lineTo(point.dx, point.dy);
    }
    areaPath
      ..lineTo(coords.last.dx, plotBottom)
      ..close();

    final areaPaint = Paint()
      ..color = VoxoraColors.primary.withValues(alpha: 0.09)
      ..style = PaintingStyle.fill;
    canvas.drawPath(areaPath, areaPaint);

    // Main line path.
    final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (var i = 1; i < coords.length; i++) {
      linePath.lineTo(coords[i].dx, coords[i].dy);
    }

    final linePaint = Paint()
      ..color = VoxoraColors.primary
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, linePaint);

    // Data markers and X-axis labels.
    final dotFillPaint = Paint()..color = VoxoraColors.card;
    final dotStrokePaint = Paint()
      ..color = VoxoraColors.primary
      ..strokeWidth = 1.75
      ..style = PaintingStyle.stroke;
    final activeDotFillPaint = Paint()..color = VoxoraColors.primary;
    final activeRingPaint = Paint()
      ..color = VoxoraColors.primary.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;

    for (var i = 0; i < coords.length; i++) {
      final pt = coords[i];
      final isLast = i == coords.length - 1;

      if (isLast) {
        canvas.drawCircle(pt, 7, activeRingPaint);
        canvas.drawCircle(pt, 3.5, activeDotFillPaint);
      } else {
        canvas.drawCircle(pt, 3, dotFillPaint);
        canvas.drawCircle(pt, 3, dotStrokePaint);
      }

      final xPainter = TextPainter(
        text: TextSpan(
          text: points[i].label,
          style: VoxoraTypography.monoSmall.copyWith(
            fontSize: 10,
            color: isLast ? VoxoraColors.textPrimary : VoxoraColors.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final rawX = pt.dx - xPainter.width / 2;
      final clampedX = rawX.clamp(0.0, size.width - xPainter.width);
      xPainter.paint(canvas, Offset(clampedX, plotBottom + VoxoraSpacing.xs));
    }
  }

  @override
  bool shouldRepaint(covariant _ReadinessTrendPainter oldDelegate) {
    if (oldDelegate.fullScale != fullScale) return true;
    if (oldDelegate.points.length != points.length) return true;
    for (var i = 0; i < points.length; i++) {
      if (oldDelegate.points[i].score != points[i].score ||
          oldDelegate.points[i].label != points[i].label) {
        return true;
      }
    }
    return false;
  }
}
