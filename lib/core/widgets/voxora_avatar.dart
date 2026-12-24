import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';

/// Compact initials avatar styled with canonical dark surface and border tokens.
class VoxoraAvatar extends StatelessWidget {
  const VoxoraAvatar({
    super.key,
    required this.initials,
    this.size = 32,
    this.onTap,
    this.highlighted = false,
  });

  /// Shown in the avatar; a generic person icon is used when empty.
  final String initials;
  final double size;
  final VoidCallback? onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: highlighted ? VoxoraColors.primary : VoxoraColors.background,
        shape: BoxShape.circle,
        border: Border.all(
          color: highlighted ? VoxoraColors.primary : VoxoraColors.borderStrong,
          width: VoxoraSpacing.borderWidth,
        ),
      ),
      child: initials.isEmpty
          ? Icon(
              LucideIcons.user,
              size: size * 0.5,
              color: VoxoraColors.textSecondary,
            )
          : Text(
              initials.toUpperCase(),
              style: VoxoraTypography.monoSmall.copyWith(
                fontSize: size * 0.36,
                fontWeight: FontWeight.w600,
                color: highlighted
                    ? VoxoraColors.onPrimary
                    : VoxoraColors.textPrimary,
              ),
            ),
    );

    if (onTap == null) return avatar;

    return InkWell(
      onTap: onTap,
      borderRadius: VoxoraSpacing.borderRadiusPill,
      child: Padding(
        padding: const EdgeInsets.all(VoxoraSpacing.xxs),
        child: avatar,
      ),
    );
  }
}
