import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';

/// Minimal reusable empty / placeholder view for unbuilt routes and empty lists.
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(VoxoraSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: VoxoraColors.surface,
                borderRadius: VoxoraSpacing.borderRadiusMd,
                border: Border.all(
                  color: VoxoraColors.border,
                  width: VoxoraSpacing.borderWidth,
                ),
              ),
              child: Icon(icon, size: 22, color: VoxoraColors.textSecondary),
            ),
            const SizedBox(height: VoxoraSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: VoxoraTypography.titleMedium,
            ),
            const SizedBox(height: VoxoraSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: VoxoraTypography.bodyMedium,
            ),
            if (action != null) ...[
              const SizedBox(height: VoxoraSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
