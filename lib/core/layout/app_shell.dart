import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/config/app_constants.dart';
import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';

/// Mobile navigation shell adapting the `#1A1A1F` sidebar chrome into
/// a touch-friendly Android top bar and bottom navigation bar.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const List<_ShellDestination> _destinations = [
    _ShellDestination(label: 'Home', icon: LucideIcons.house),
    _ShellDestination(label: 'Setup', icon: LucideIcons.slidersHorizontal),
    _ShellDestination(label: 'History', icon: LucideIcons.history),
    _ShellDestination(label: 'Profile', icon: LucideIcons.user),
  ];

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;

    return Scaffold(
      backgroundColor: VoxoraColors.background,
      appBar: AppBar(
        backgroundColor: VoxoraColors.sidebar,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: VoxoraColors.primary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: VoxoraSpacing.xs),
            const Text(
              AppConstants.appName,
              style: TextStyle(
                fontFamily: VoxoraTypography.uiFontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
                color: VoxoraColors.textPrimary,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: VoxoraSpacing.md),
            child: Center(
              child: Text(
                _destinations[currentIndex].label,
                style: VoxoraTypography.labelMedium.copyWith(
                  color: VoxoraColors.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: navigationShell,
      ),
      bottomNavigationBar: _VoxoraBottomNav(
        destinations: _destinations,
        currentIndex: currentIndex,
        onSelected: _onDestinationSelected,
      ),
    );
  }
}

class _ShellDestination {
  const _ShellDestination({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

class _VoxoraBottomNav extends StatelessWidget {
  const _VoxoraBottomNav({
    required this.destinations,
    required this.currentIndex,
    required this.onSelected,
  });

  final List<_ShellDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: VoxoraColors.sidebar,
        border: Border(
          top: BorderSide(
            color: VoxoraColors.border,
            width: VoxoraSpacing.borderWidth,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: _BottomNavItem(
                    label: destinations[i].label,
                    icon: destinations[i].icon,
                    selected: i == currentIndex,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? VoxoraColors.primary : VoxoraColors.textMuted;

    return InkWell(
      onTap: onTap,
      splashColor: VoxoraColors.primary.withValues(alpha: 0.08),
      highlightColor: VoxoraColors.primary.withValues(alpha: 0.04),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: VoxoraSpacing.minTouchTarget,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: VoxoraSpacing.xxs),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: VoxoraTypography.labelSmall.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
