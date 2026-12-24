import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';
import 'dots/dot_wave.dart';

/// Empty, error, and confirmation view: the voice line gone quiet around an icon.
class VoxoraEmptyState extends StatelessWidget {
  const VoxoraEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.all(VoxoraSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 240,
            height: 72,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const DotWaveReveal(height: 56, amplitude: 0.5),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: VoxoraColors.background,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: VoxoraColors.primary,
                      width: VoxoraSpacing.borderWidth,
                    ),
                  ),
                  child: Icon(icon, size: 22, color: VoxoraColors.textPrimary),
                ),
              ],
            ),
          ),
          const SizedBox(height: VoxoraSpacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: VoxoraTypography.titleLarge,
          ),
          const SizedBox(height: VoxoraSpacing.xs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: VoxoraTypography.bodyMedium,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: VoxoraSpacing.lg),
            action!,
          ],
        ],
      ),
    );
    return LayoutBuilder(
      // Scrolls only as a full page, when large text or a short window leaves
      // no room. Inside a scrolling page the content just takes its height.
      builder: (context, constraints) => Center(
        child: constraints.hasBoundedHeight
            ? SingleChildScrollView(child: content)
            : content,
      ),
    );
  }
}
