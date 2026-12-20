import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';

/// Tonal elevation levels matching the canonical VOXORA surface hierarchy.
enum VoxoraSurfaceLevel {
  /// `#202026` secondary container surface.
  surface,

  /// `#282830` elevated card surface.
  card,
}

/// Reusable bordered container implementing VOXORA's tonal layering principle.
class VoxoraCard extends StatelessWidget {
  const VoxoraCard({
    super.key,
    required this.child,
    this.padding = VoxoraSpacing.cardInsets,
    this.level = VoxoraSurfaceLevel.card,
    this.borderColor,
    this.borderRadius = VoxoraSpacing.borderRadiusMd,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoxoraSurfaceLevel level;
  final Color? borderColor;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = switch (level) {
      VoxoraSurfaceLevel.surface => VoxoraColors.surface,
      VoxoraSurfaceLevel.card => VoxoraColors.card,
    };

    final decoration = BoxDecoration(
      color: backgroundColor,
      borderRadius: borderRadius,
      border: Border.all(
        color: borderColor ?? VoxoraColors.border,
        width: VoxoraSpacing.borderWidth,
      ),
    );

    if (onTap == null) {
      return Container(
        decoration: decoration,
        padding: padding,
        child: child,
      );
    }

    return Material(
      color: backgroundColor,
      borderRadius: borderRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        splashColor: VoxoraColors.primary.withValues(alpha: 0.08),
        highlightColor: VoxoraColors.primary.withValues(alpha: 0.04),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(
              color: borderColor ?? VoxoraColors.border,
              width: VoxoraSpacing.borderWidth,
            ),
          ),
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
