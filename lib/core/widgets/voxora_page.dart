import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';

/// Body of a full page. Deliberately plain: type and content carry the page,
/// with no grid, glow, or gradient behind them.
class VoxoraPageBody extends StatelessWidget {
  const VoxoraPageBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: VoxoraColors.background,
    child: SafeArea(child: child),
  );
}

/// Oversized page heading.
class VoxoraPageTitle extends StatelessWidget {
  const VoxoraPageTitle({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: VoxoraSpacing.xs),
      Text(title, style: VoxoraTypography.displaySmall),
      const SizedBox(height: VoxoraSpacing.xs),
      Text(subtitle, style: VoxoraTypography.bodyMedium),
    ],
  );
}
