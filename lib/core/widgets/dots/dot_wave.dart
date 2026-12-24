import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../theme/voxora_colors.dart';

/// VOXORA's signature: a voice waveform on a dot matrix.
///
/// Purely decorative, so it is hidden from screen readers.
class DotWave extends StatelessWidget {
  const DotWave({
    super.key,
    this.height = 96,
    this.color = VoxoraColors.primary,
    this.phase = 0,
    this.amplitude = 1,
    this.reveal = 1,
    this.pitch = 8,
  });

  final double height;
  final Color color;

  /// Position in the motion loop, from 0 to 1.
  final double phase;

  /// 0 draws a flat line; 1 draws full-height peaks.
  final double amplitude;

  /// Share of columns lit from the left, for entrances.
  final double reveal;

  /// Distance between dot centers.
  final double pitch;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _DotWavePainter(
            color: color,
            phase: phase,
            amplitude: amplitude,
            reveal: reveal,
            pitch: pitch,
          ),
        ),
      ),
    ),
  );
}

class _DotWavePainter extends CustomPainter {
  const _DotWavePainter({
    required this.color,
    required this.phase,
    required this.amplitude,
    required this.reveal,
    required this.pitch,
  });

  final Color color;
  final double phase;
  final double amplitude;
  final double reveal;
  final double pitch;

  double _level(double t) {
    final turn = phase * 2 * math.pi;
    final envelope = math.pow(math.sin(math.pi * t), 1.4).toDouble();
    final voice =
        0.55 * math.sin(t * 21 + turn * 2).abs() +
        0.3 * math.sin(t * 47 - turn * 3).abs() +
        0.15 * math.sin(t * 83 + turn).abs();
    return envelope * voice * amplitude;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final columns = (size.width / pitch).floor();
    final rows = (size.height / pitch).floor() | 1;
    if (columns < 2) return;
    final left = (size.width - (columns - 1) * pitch) / 2;
    final top = (size.height - (rows - 1) * pitch) / 2;
    final middle = rows ~/ 2;
    final off = <double>[];
    final lit = <double>[];
    final core = <double>[];
    for (var column = 0; column < columns; column++) {
      final t = column / (columns - 1);
      final reach = t <= reveal ? (_level(t) * (middle + 1)).round() : 0;
      for (var row = 0; row < rows; row++) {
        final distance = (row - middle).abs();
        final target = distance > reach
            ? off
            : distance == reach && reach > 0
            ? lit
            : core;
        target
          ..add(left + column * pitch)
          ..add(top + row * pitch);
      }
    }
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = pitch * 0.34
      ..color = VoxoraColors.dotOff;
    canvas.drawRawPoints(PointMode.points, Float32List.fromList(off), paint);
    paint.strokeWidth = pitch * 0.62;
    canvas
      ..drawRawPoints(
        PointMode.points,
        Float32List.fromList(lit),
        paint..color = color.withValues(alpha: 0.55),
      )
      ..drawRawPoints(
        PointMode.points,
        Float32List.fromList(core),
        paint..color = color,
      );
  }

  @override
  bool shouldRepaint(_DotWavePainter old) =>
      old.phase != phase ||
      old.amplitude != amplitude ||
      old.reveal != reveal ||
      old.color != color ||
      old.pitch != pitch;
}

/// A [DotWave] that sweeps in once.
class DotWaveReveal extends StatelessWidget {
  const DotWaveReveal({
    super.key,
    this.height = 96,
    this.pitch = 8,
    this.amplitude = 1,
    this.color = VoxoraColors.primary,
  });

  final double height;
  final double pitch;
  final double amplitude;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 1100),
    curve: Curves.easeOutCubic,
    builder: (context, value, _) => DotWave(
      height: height,
      pitch: pitch,
      color: color,
      reveal: value,
      amplitude: amplitude,
      phase: value * 0.18,
    ),
  );
}
