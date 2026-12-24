import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';

/// Inline message for demo-data disclosure and recoverable form errors.
class VoxoraNotice extends StatelessWidget {
  const VoxoraNotice({super.key, required this.message, this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final foreground = isError ? VoxoraColors.error : VoxoraColors.textMuted;

    return Semantics(
      liveRegion: isError,
      child: Container(
        padding: const EdgeInsets.all(VoxoraSpacing.sm),
        decoration: BoxDecoration(
          color: isError ? VoxoraColors.errorSubtle : VoxoraColors.surface,
          borderRadius: VoxoraSpacing.borderRadiusSm,
          border: Border.all(
            color: isError ? VoxoraColors.errorBorder : VoxoraColors.border,
            width: VoxoraSpacing.borderWidth,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError ? LucideIcons.circleAlert : LucideIcons.info,
              size: 16,
              color: foreground,
            ),
            const SizedBox(width: VoxoraSpacing.xs),
            Expanded(
              child: Text(
                message,
                style: VoxoraTypography.bodySmall.copyWith(
                  color: VoxoraColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
