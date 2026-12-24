import 'package:material_ui/material_ui.dart';

import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';
import 'dots/dot_backdrop.dart';

/// Body of a full page: the dot-grid background behind a safe area.
class VoxoraPageBody extends StatelessWidget {
  const VoxoraPageBody({super.key, required this.child, this.glow = false});

  final Widget child;
  final bool glow;

  @override
  Widget build(BuildContext context) => DotBackdrop(
    glow: glow,
    child: SafeArea(child: child),
  );
}

/// Oversized page heading with a small category label above it.
class VoxoraPageTitle extends StatelessWidget {
  const VoxoraPageTitle({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: VoxoraSpacing.xs),
      ExcludeSemantics(child: Text(eyebrow, style: VoxoraTypography.eyebrow)),
      const SizedBox(height: VoxoraSpacing.sm),
      Text(title, style: VoxoraTypography.displaySmall),
      const SizedBox(height: VoxoraSpacing.xs),
      Text(subtitle, style: VoxoraTypography.bodyMedium),
    ],
  );
}
