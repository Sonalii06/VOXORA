import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';
import 'voxora_card.dart';

/// Compact monospace readout tile for timers, scores, turn counts, and latency.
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

    return VoxoraCard(
      level: VoxoraSurfaceLevel.surface,
      padding: const EdgeInsets.all(VoxoraSpacing.sm),
      borderColor: highlight ? VoxoraColors.primaryBorder : VoxoraColors.border,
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
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: VoxoraTypography.monoMedium.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
