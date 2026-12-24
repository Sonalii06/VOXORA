import 'package:material_ui/material_ui.dart';

import '../../app/config/app_constants.dart';
import '../theme/voxora_colors.dart';
import '../theme/voxora_typography.dart';

/// VOXORA in its dot-matrix face, followed by the red signal dot.
class VoxoraWordmark extends StatelessWidget {
  const VoxoraWordmark({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    // A logo, so it does not grow with the reading size.
    return MediaQuery.withNoTextScaling(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            AppConstants.appName,
            style: VoxoraTypography.monoDisplay.copyWith(
              fontSize: size,
              letterSpacing: 0,
            ),
          ),
          Container(
            width: size * 0.26,
            height: size * 0.26,
            margin: EdgeInsets.only(left: size * 0.16, bottom: size * 0.2),
            decoration: const BoxDecoration(
              color: VoxoraColors.primary,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}
