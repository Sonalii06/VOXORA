import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import 'dots/dot_backdrop.dart';

/// Static dotted placeholder block for loading layouts.
class VoxoraSkeletonBox extends StatelessWidget {
  const VoxoraSkeletonBox({
    super.key,
    required this.height,
    this.widthFactor = 1.0,
  });

  final double height;
  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: VoxoraColors.surface,
          borderRadius: VoxoraSpacing.borderRadiusMd,
          border: Border.all(
            color: VoxoraColors.border,
            width: VoxoraSpacing.borderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: const DotBackdrop(child: SizedBox.expand()),
      ),
    );
  }
}
