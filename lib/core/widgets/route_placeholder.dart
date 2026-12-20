import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';
import 'voxora_badge.dart';
import 'voxora_empty_state.dart';

/// Temporary Step 1 placeholder displayed while feature screens are pending review.
class RoutePlaceholder extends StatelessWidget {
  const RoutePlaceholder({
    super.key,
    required this.title,
    required this.routePath,
    required this.icon,
    this.showBackBar = false,
  });

  final String title;
  final String routePath;
  final IconData icon;
  final bool showBackBar;

  @override
  Widget build(BuildContext context) {
    final content = VoxoraEmptyState(
      icon: icon,
      title: title,
      message: 'Foundation route configured. Ready for screen implementation after Step 1 review.',
      action: VoxoraBadge(
        label: routePath,
        tone: VoxoraBadgeTone.neutral,
        icon: LucideIcons.fileText,
        mono: true,
      ),
    );

    if (!showBackBar) {
      return Container(
        color: VoxoraColors.background,
        child: content,
      );
    }

    return Scaffold(
      backgroundColor: VoxoraColors.background,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          tooltip: 'Back',
        ),
        title: Text(title, style: VoxoraTypography.titleLarge),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(VoxoraSpacing.md),
          child: content,
        ),
      ),
    );
  }
}
