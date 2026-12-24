import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';
import 'voxora_motion.dart';

/// Dot-matrix readout for scores, counts, and durations.
///
/// Place several in a [VoxoraStatStrip] to join them into one panel.
class VoxoraTelemetryTile extends StatelessWidget {
  const VoxoraTelemetryTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.highlight = false,
  });

  final String label;
  final String value;
  final IconData? icon;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final valueColor = highlight
        ? VoxoraColors.primary
        : VoxoraColors.textPrimary;

    return Padding(
      padding: const EdgeInsets.all(VoxoraSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: VoxoraColors.textMuted),
                const SizedBox(width: VoxoraSpacing.xxs),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: VoxoraTypography.labelSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: VoxoraTypography.monoDisplay.copyWith(
                fontSize: 30,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Joins [tiles] into one hairline panel, [perRow] to a row.
class VoxoraStatStrip extends StatelessWidget {
  const VoxoraStatStrip({super.key, required this.tiles, this.perRow});

  final List<Widget> tiles;

  /// Defaults to a single row.
  final int? perRow;

  @override
  Widget build(BuildContext context) {
    const line = BorderSide(color: VoxoraColors.border);
    final columns = perRow ?? tiles.length;
    return CornerMarks(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: VoxoraColors.surface,
          border: Border.all(color: VoxoraColors.border),
        ),
        child: Column(
          children: [
            for (var start = 0; start < tiles.length; start += columns)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (
                      var i = start;
                      i < start + columns && i < tiles.length;
                      i++
                    )
                      Expanded(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border(
                              left: i > start ? line : BorderSide.none,
                              top: start > 0 ? line : BorderSide.none,
                            ),
                          ),
                          child: tiles[i],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
