import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';

/// Visual tone for [VoxoraBadge].
enum VoxoraBadgeTone { neutral, accent }

/// Compact status, mode, or telemetry pill built from canonical palette tokens.
class VoxoraBadge extends StatelessWidget {
  const VoxoraBadge({
    super.key,
    required this.label,
    this.tone = VoxoraBadgeTone.neutral,
    this.icon,
    this.mono = false,
  });

  final String label;
  final VoxoraBadgeTone tone;
  final IconData? icon;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = switch (tone) {
      VoxoraBadgeTone.neutral => VoxoraColors.surface,
      VoxoraBadgeTone.accent => VoxoraColors.primarySubtle,
    };

    final borderColor = switch (tone) {
      VoxoraBadgeTone.neutral => VoxoraColors.border,
      VoxoraBadgeTone.accent => VoxoraColors.primaryBorder,
    };

    final foregroundColor = switch (tone) {
      VoxoraBadgeTone.neutral => VoxoraColors.textSecondary,
      VoxoraBadgeTone.accent => VoxoraColors.primary,
    };

    final textStyle = (mono
            ? VoxoraTypography.monoSmall
            : VoxoraTypography.labelSmall)
        .copyWith(color: foregroundColor);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: VoxoraSpacing.xs,
        vertical: VoxoraSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: VoxoraSpacing.borderRadiusPill,
        border: Border.all(
          color: borderColor,
          width: VoxoraSpacing.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foregroundColor),
            const SizedBox(width: VoxoraSpacing.xxs),
          ],
          Text(label, style: textStyle),
        ],
      ),
    );
  }
}
