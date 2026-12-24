import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';

/// Visual tone for [VoxoraBadge].
enum VoxoraBadgeTone {
  neutral,
  accent,
  success,
  warning,
  error;

  /// Tone used for score badges across session lists.
  static VoxoraBadgeTone forScore(int? score) {
    if (score == null) return VoxoraBadgeTone.neutral;
    if (score >= 85) return VoxoraBadgeTone.success;
    if (score >= 75) return VoxoraBadgeTone.neutral;
    return VoxoraBadgeTone.warning;
  }
}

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
      VoxoraBadgeTone.neutral => VoxoraColors.background,
      VoxoraBadgeTone.accent => VoxoraColors.primarySubtle,
      VoxoraBadgeTone.success => VoxoraColors.successSubtle,
      VoxoraBadgeTone.warning => VoxoraColors.warningSubtle,
      VoxoraBadgeTone.error => VoxoraColors.errorSubtle,
    };

    final borderColor = switch (tone) {
      VoxoraBadgeTone.neutral => VoxoraColors.border,
      VoxoraBadgeTone.accent => VoxoraColors.primaryBorder,
      VoxoraBadgeTone.success => VoxoraColors.successBorder,
      VoxoraBadgeTone.warning => VoxoraColors.warningBorder,
      VoxoraBadgeTone.error => VoxoraColors.errorBorder,
    };

    final foregroundColor = switch (tone) {
      VoxoraBadgeTone.neutral => VoxoraColors.textSecondary,
      VoxoraBadgeTone.accent => VoxoraColors.primary,
      VoxoraBadgeTone.success => VoxoraColors.success,
      VoxoraBadgeTone.warning => VoxoraColors.warning,
      VoxoraBadgeTone.error => VoxoraColors.error,
    };

    final textStyle = VoxoraTypography.monoSmall.copyWith(
      color: foregroundColor,
      fontWeight: mono ? FontWeight.w700 : FontWeight.w500,
      letterSpacing: 0,
    );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: VoxoraSpacing.xs,
        vertical: VoxoraSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: VoxoraSpacing.borderRadiusXs,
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
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle,
            ),
          ),
        ],
      ),
    );
  }
}
