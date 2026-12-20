import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';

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

    final (background, pressedBackground, foreground, border) = switch (variant) {
      VoxoraButtonVariant.primary => (
        enabled ? VoxoraColors.primary : VoxoraColors.card,
        VoxoraColors.primaryHover,
        enabled ? VoxoraColors.onPrimary : VoxoraColors.textMuted,
        enabled ? VoxoraColors.primary : VoxoraColors.border,
      ),
      VoxoraButtonVariant.secondary => (
        VoxoraColors.card,
        VoxoraColors.surface,
        enabled ? VoxoraColors.textPrimary : VoxoraColors.textMuted,
        VoxoraColors.border,
      ),
      VoxoraButtonVariant.ghost => (
        Colors.transparent,
        VoxoraColors.surface,
        enabled ? VoxoraColors.textSecondary : VoxoraColors.textMuted,
        Colors.transparent,
      ),
    };

    final content = Row(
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
    );

    final style = ButtonStyle(
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      minimumSize: const WidgetStatePropertyAll(
        Size(VoxoraSpacing.minTouchTarget, VoxoraSpacing.minTouchTarget),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: VoxoraSpacing.md,
          vertical: VoxoraSpacing.sm,
        ),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: VoxoraSpacing.borderRadiusSm,
          side: BorderSide(color: border, width: VoxoraSpacing.borderWidth),
        ),
      ),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.hovered)) {
          return pressedBackground;
        }
        return background;
      }),
      foregroundColor: WidgetStatePropertyAll(foreground),
      overlayColor: WidgetStatePropertyAll(
        variant == VoxoraButtonVariant.primary
            ? VoxoraColors.primaryHover.withValues(alpha: 0.2)
            : VoxoraColors.textPrimary.withValues(alpha: 0.06),
      ),
    );

    final button = TextButton(
      onPressed: onPressed,
      style: style,
      child: content,
    );

    if (expand) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}
