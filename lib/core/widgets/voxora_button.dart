import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';
import 'voxora_motion.dart';

/// Supported visual variants for [VoxoraButton].
enum VoxoraButtonVariant { primary, secondary, ghost }

/// Touch-friendly VOXORA button enforcing a 48dp minimum target height.
class VoxoraButton extends StatelessWidget {
  const VoxoraButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = VoxoraButtonVariant.primary,
    this.icon,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final VoxoraButtonVariant variant;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final isPrimary = variant == VoxoraButtonVariant.primary;

    final foreground = !enabled
        ? VoxoraColors.textMuted
        : switch (variant) {
            VoxoraButtonVariant.primary => VoxoraColors.onPrimary,
            VoxoraButtonVariant.secondary => VoxoraColors.textPrimary,
            VoxoraButtonVariant.ghost => VoxoraColors.textSecondary,
          };

    Color background(Set<WidgetState> states) {
      final isActive =
          states.contains(WidgetState.pressed) ||
          states.contains(WidgetState.hovered);
      if (!enabled) {
        return isPrimary ? VoxoraColors.card : Colors.transparent;
      }
      return switch (variant) {
        VoxoraButtonVariant.primary =>
          isActive ? VoxoraColors.primaryHover : VoxoraColors.primary,
        VoxoraButtonVariant.secondary =>
          isActive ? VoxoraColors.card : VoxoraColors.background,
        VoxoraButtonVariant.ghost =>
          isActive ? VoxoraColors.surface : Colors.transparent,
      };
    }

    BorderSide border(Set<WidgetState> states) {
      final color = states.contains(WidgetState.focused)
          ? VoxoraColors.textPrimary
          : variant == VoxoraButtonVariant.ghost || (isPrimary && enabled)
          ? Colors.transparent
          : states.contains(WidgetState.hovered)
          ? VoxoraColors.textMuted
          : VoxoraColors.borderStrong;
      return BorderSide(color: color, width: VoxoraSpacing.borderWidth);
    }

    final button = PressScale(
      enabled: enabled,
      child: TextButton(
        onPressed: onPressed,
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(VoxoraSpacing.minTouchTarget, 52),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(
              horizontal: VoxoraSpacing.lg,
              vertical: VoxoraSpacing.sm,
            ),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: VoxoraSpacing.borderRadiusSm),
          ),
          side: WidgetStateProperty.resolveWith(border),
          backgroundColor: WidgetStateProperty.resolveWith(background),
          foregroundColor: WidgetStatePropertyAll(foreground),
          overlayColor: WidgetStatePropertyAll(
            foreground.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: foreground),
              const SizedBox(width: VoxoraSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: VoxoraTypography.labelLarge.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
