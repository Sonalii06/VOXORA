import 'package:material_ui/material_ui.dart';

import '../../services/interview_models.dart';
import '../../theme/voxora_colors.dart';

/// Hand-drawn dot-matrix pictograms. `#` is lit and `r` is the red accent.
enum DotGlyphShape {
  viva([
    '....###....',
    '....###....',
    '....###....',
    '..#.###.#..',
    '..#.###.#..',
    '..#.....#..',
    '...#####...',
    '.....r.....',
    '...rrrrr...',
  ]),
  technical([
    '...........',
    '...#..r.#..',
    '..#...r..#.',
    '.#....r...#',
    '#....r....#',
    '.#..r....#.',
    '..#.r...#..',
    '...#r..#...',
    '...........',
  ]),
  placement([
    '...#####...',
    '...#...#...',
    '###########',
    '#.........#',
    '#....r....#',
    '#####r#####',
    '#.........#',
    '#.........#',
    '###########',
  ]),
  projectDefence([
    '.###.......',
    '.###...rrr.',
    '.###...rrr.',
    '..#....rrr.',
    '..#.....#..',
    '..#....##..',
    '..######...',
    '.###.......',
    '.###.......',
  ]);

  const DotGlyphShape(this.rows);

  final List<String> rows;

  static DotGlyphShape forMode(InterviewMode mode) => switch (mode) {
    InterviewMode.viva => viva,
    InterviewMode.technical => technical,
    InterviewMode.placement => placement,
    InterviewMode.projectDefence => projectDefence,
  };
}

class DotGlyph extends StatelessWidget {
  const DotGlyph(
    this.shape, {
    super.key,
    this.pitch = 5,
    this.color = VoxoraColors.textPrimary,
    this.accent = VoxoraColors.primary,
    this.unlit,
  });

  final DotGlyphShape shape;
  final double pitch;
  final Color color;
  final Color accent;

  /// Defaults to the standard unlit dot.
  final Color? unlit;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(pitch * shape.rows.first.length, pitch * shape.rows.length),
      painter: _DotGlyphPainter(
        shape,
        pitch,
        color,
        accent,
        unlit ?? VoxoraColors.dotOff,
      ),
    ),
  );
}

class _DotGlyphPainter extends CustomPainter {
  const _DotGlyphPainter(
    this.shape,
    this.pitch,
    this.color,
    this.accent,
    this.unlit,
  );

  final DotGlyphShape shape;
  final double pitch;
  final Color color;
  final Color accent;
  final Color unlit;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final (y, row) in shape.rows.indexed) {
      for (var x = 0; x < row.length; x++) {
        final cell = row[x];
        paint.color = switch (cell) {
          '#' => color,
          'r' => accent,
          _ => unlit,
        };
        canvas.drawCircle(
          Offset((x + 0.5) * pitch, (y + 0.5) * pitch),
          pitch * (cell == '.' ? 0.18 : 0.4),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DotGlyphPainter old) =>
      old.shape != shape || old.color != color || old.accent != accent;
}
