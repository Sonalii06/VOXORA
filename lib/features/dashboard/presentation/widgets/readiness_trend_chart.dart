import 'package:material_ui/material_ui.dart';

import '../../../../core/services/interview_models.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';

/// Scores as columns of dots from 0 to 100, with the latest session in red.
class ReadinessTrendChart extends StatelessWidget {
  const ReadinessTrendChart({
    super.key,
    required this.points,
    this.height = 188,
  });

  final List<ReadinessTrendPoint> points;
  final double height;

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
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, reveal, _) => CustomPaint(
          painter: _ReadinessTrendPainter(points: points, reveal: reveal),
        ),
      ),
    );
  }
}

class _ReadinessTrendPainter extends CustomPainter {
  _ReadinessTrendPainter({required this.points, required this.reveal});

  final List<ReadinessTrendPoint> points;
  final double reveal;

  static const double _leftInset = 32;
  static const double _rightInset = 10;
  static const double _topInset = 20;
  static const double _bottomInset = 24;

  static const List<int> _yTicks = [0, 50, 100];
  static const double _minY = 0;
  static const double _maxY = 100;

  @override
  void paint(Canvas canvas, Size size) {
    final plotWidth = (size.width - _leftInset - _rightInset).clamp(
      1.0,
      double.infinity,
    );
    final plotHeight = (size.height - _topInset - _bottomInset).clamp(
      1.0,
      double.infinity,
    );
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
        Offset(
          _leftInset - labelPainter.width - 8,
          y - labelPainter.height / 2,
        ),
      );
    }

    const pitch = 7.0;
    final slot = plotWidth / points.length;
    final dotsAcross = (slot * 0.5 / pitch).floor().clamp(2, 5);
    final dotsUp = (plotHeight / pitch).floor();
    final paint = Paint();

    for (final (i, point) in points.indexed) {
      final isLast = i == points.length - 1;
      final center = _leftInset + slot * (i + 0.5);
      final level =
          (point.score.clamp(_minY, _maxY) - _minY) / (_maxY - _minY) * reveal;
      final lit = (level * dotsUp).round();
      for (var row = 0; row < dotsUp; row++) {
        final isLit = row < lit;
        paint.color = !isLit
            ? VoxoraColors.dotOff
            : isLast
            ? VoxoraColors.primary
            : VoxoraColors.textPrimary;
        for (var column = 0; column < dotsAcross; column++) {
          canvas.drawCircle(
            Offset(
              center + (column - (dotsAcross - 1) / 2) * pitch,
              plotBottom - (row + 0.5) * pitch,
            ),
            isLit ? 2.5 : 1,
            paint,
          );
        }
      }

      void label(String text, double y, Color color) {
        final painter = TextPainter(
          text: TextSpan(
            text: text,
            style: VoxoraTypography.monoSmall.copyWith(
              fontSize: 10,
              color: color,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final x = (center - painter.width / 2).clamp(
          0.0,
          size.width - painter.width,
        );
        painter.paint(canvas, Offset(x, y));
      }

      final ink = isLast ? VoxoraColors.textPrimary : VoxoraColors.textMuted;
      label('${point.score}', plotBottom - lit * pitch - 16, ink);
      label(point.label, plotBottom + VoxoraSpacing.xs, ink);
    }
  }

  @override
  bool shouldRepaint(covariant _ReadinessTrendPainter oldDelegate) {
    if (oldDelegate.reveal != reveal) return true;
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
