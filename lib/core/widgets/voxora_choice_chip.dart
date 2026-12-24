import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';

/// Single-select pill used for topics, filters, and preference options.
class VoxoraChoiceChip extends StatelessWidget {
  const VoxoraChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? VoxoraColors.primary : VoxoraColors.background,
      borderRadius: VoxoraSpacing.borderRadiusPill,
      child: InkWell(
        onTap: onTap,
        borderRadius: VoxoraSpacing.borderRadiusPill,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: VoxoraSpacing.md,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            borderRadius: VoxoraSpacing.borderRadiusPill,
            border: Border.all(
              color: selected
                  ? VoxoraColors.primary
                  : VoxoraColors.borderStrong,
              width: VoxoraSpacing.borderWidth,
            ),
          ),
          child: Text(
            label,
            style: VoxoraTypography.labelMedium.copyWith(
              color: selected
                  ? VoxoraColors.onPrimary
                  : VoxoraColors.textPrimary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
