import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/config/app_constants.dart';
import '../mock/mock_services.dart';
import '../services/interview_models.dart';
import '../services/profile_repository.dart';
import '../state/app_settings_controller.dart';
import '../state/session_history_controller.dart';
import '../state/user_profile_controller.dart';
import '../theme/voxora_colors.dart';
import '../theme/voxora_spacing.dart';
import '../theme/voxora_typography.dart';
import '../utils/formatters.dart';
import '../widgets/voxora_avatar.dart';
import '../widgets/voxora_badge.dart';
import '../widgets/voxora_card.dart';
import '../widgets/voxora_empty_state.dart';
import '../widgets/voxora_wordmark.dart';
import 'voxora_breakpoints.dart';

/// Navigation around the main screens: a permanent sidebar on wide windows,
/// and a header, drawer, and bottom bar on phones and tablets.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<_ShellDestination> _destinations = [
    _ShellDestination(label: 'Overview', icon: LucideIcons.layoutDashboard),
    _ShellDestination(label: 'New Interview', icon: LucideIcons.circlePlus),
    _ShellDestination(label: 'History', icon: LucideIcons.history),
    _ShellDestination(label: 'Performance', icon: LucideIcons.trendingUp),
  ];

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _showSearchSheet(
    BuildContext context,
    List<InterviewSessionRecord> sessions, {
    required bool isDemo,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: VoxoraColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(VoxoraSpacing.radiusMd),
        ),
        side: BorderSide(
          color: VoxoraColors.border,
          width: VoxoraSpacing.borderWidth,
        ),
      ),
      builder: (sheetContext) => _QuickSearchSheet(
        sessions: sessions,
        isDemo: isDemo,
        onSelectSession: (sessionId) {
          Navigator.of(sheetContext).pop();
          context.push(AppRoutes.feedbackFor(sessionId));
        },
        onSelectMode: (mode) {
          Navigator.of(sheetContext).pop();
          context.go(AppRoutes.setupWithMode(mode.name));
        },
      ),
    );
  }

  void _showNotificationsSheet(
    BuildContext context,
    List<AppNotificationItem> notifications, {
    required bool enabled,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: VoxoraColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(VoxoraSpacing.radiusMd),
        ),
        side: BorderSide(
          color: VoxoraColors.border,
          width: VoxoraSpacing.borderWidth,
        ),
      ),
      builder: (sheetContext) =>
          _NotificationsSheet(notifications: notifications, enabled: enabled),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = navigationShell.currentIndex;
    final overviewAsync = ref.watch(dashboardOverviewProvider);
    final sessions = ref.watch(sessionHistoryProvider);
    final notificationsEnabled = ref.watch(
      currentAppSettingsProvider.select((s) => s.notificationsEnabled),
    );

    // Identity comes only from the saved profile, never from sample data.
    final profile = ref.watch(userProfileProvider).value ?? const UserProfile();
    final hasName = profile.fullName.isNotEmpty;
    final initials = profile.initials;
    final fullName = hasName ? profile.fullName : 'Set up your profile';
    final roleTarget = switch (profile.targetRole) {
      final String role when role.isNotEmpty => role,
      _ => hasName ? 'No target role yet' : 'Add your name and role',
    };
    final List<AppNotificationItem> notifications = notificationsEnabled
        ? overviewAsync.value?.notifications ?? const []
        : const [];
    final hasUnread = notifications.any((n) => n.unread);

    final isWide =
        MediaQuery.sizeOf(context).width >= VoxoraBreakpoints.sidebar;

    Widget menu({required bool closesOnSelect}) => _NavigationMenu(
      destinations: _destinations,
      currentIndex: currentIndex,
      fullName: fullName,
      initials: initials,
      subtitle: roleTarget,
      onSelectDestination: (index) {
        if (closesOnSelect) Navigator.of(context).pop();
        _onDestinationSelected(index);
      },
      onOpenRoute: (route) {
        if (closesOnSelect) Navigator.of(context).pop();
        context.push(route);
      },
    );

    final scaffold = Scaffold(
      backgroundColor: VoxoraColors.background,
      appBar: AppBar(
        backgroundColor: VoxoraColors.background,
        titleSpacing: isWide ? VoxoraSpacing.xl : 0,
        automaticallyImplyLeading: false,
        leading: isWide
            ? null
            : Builder(
                builder: (scaffoldContext) => IconButton(
                  onPressed: () => Scaffold.of(scaffoldContext).openDrawer(),
                  icon: const Icon(LucideIcons.menu, size: 20),
                  tooltip: 'Open navigation menu',
                ),
              ),
        title: Text(
          _destinations[currentIndex].label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: VoxoraTypography.monoMedium.copyWith(fontSize: 14),
        ),
        actions: [
          IconButton(
            onPressed: () => _showSearchSheet(
              context,
              sessions,
              isDemo: ref.read(sessionHistoryRepositoryProvider).isDemo,
            ),
            icon: const Icon(LucideIcons.search, size: 19),
            tooltip: 'Search sessions and topics',
          ),
          IconButton(
            onPressed: () => _showNotificationsSheet(
              context,
              notifications,
              enabled: notificationsEnabled,
            ),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(LucideIcons.bell, size: 19),
                if (hasUnread)
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: VoxoraColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: VoxoraColors.sidebar,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            tooltip: 'Notifications',
          ),
          Padding(
            padding: const EdgeInsets.only(right: VoxoraSpacing.xs),
            child: VoxoraAvatar(
              initials: initials,
              size: 30,
              onTap: () => context.push(AppRoutes.profile),
            ),
          ),
        ],
      ),
      drawer: isWide
          ? null
          : Drawer(
              width: 300,
              backgroundColor: VoxoraColors.sidebar,
              shape: const RoundedRectangleBorder(
                side: BorderSide(color: VoxoraColors.border),
              ),
              child: menu(closesOnSelect: true),
            ),
      body: SafeArea(top: false, bottom: false, child: navigationShell),
      bottomNavigationBar: isWide
          ? null
          : _VoxoraBottomNav(
              destinations: _destinations,
              currentIndex: currentIndex,
              onSelected: _onDestinationSelected,
            ),
    );

    if (!isWide) return scaffold;
    return Material(
      color: VoxoraColors.sidebar,
      child: Row(
        children: [
          SizedBox(width: 264, child: menu(closesOnSelect: false)),
          const VerticalDivider(width: 1, color: VoxoraColors.border),
          Expanded(child: scaffold),
        ],
      ),
    );
  }
}

class _ShellDestination {
  const _ShellDestination({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

/// Contents of the drawer and the desktop sidebar.
class _NavigationMenu extends StatelessWidget {
  const _NavigationMenu({
    required this.destinations,
    required this.currentIndex,
    required this.fullName,
    required this.initials,
    required this.subtitle,
    required this.onSelectDestination,
    required this.onOpenRoute,
  });

  final List<_ShellDestination> destinations;
  final int currentIndex;
  final String fullName;
  final String initials;
  final String subtitle;
  final ValueChanged<int> onSelectDestination;
  final ValueChanged<String> onOpenRoute;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              VoxoraSpacing.md,
              VoxoraSpacing.lg,
              VoxoraSpacing.md,
              VoxoraSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const VoxoraWordmark(),
                const SizedBox(height: VoxoraSpacing.xxs),
                Text(
                  AppConstants.tagline,
                  style: VoxoraTypography.bodySmall.copyWith(
                    color: VoxoraColors.textMuted,
                  ),
                ),
                const SizedBox(height: VoxoraSpacing.md),
                VoxoraCard(
                  level: VoxoraSurfaceLevel.surface,
                  padding: const EdgeInsets.all(VoxoraSpacing.sm),
                  borderRadius: VoxoraSpacing.borderRadiusSm,
                  onTap: () => onOpenRoute(AppRoutes.profile),
                  child: Row(
                    children: [
                      VoxoraAvatar(initials: initials, size: 36),
                      const SizedBox(width: VoxoraSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: VoxoraTypography.titleMedium.copyWith(
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: VoxoraTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: VoxoraSpacing.sm,
                vertical: VoxoraSpacing.sm,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    VoxoraSpacing.xs,
                    VoxoraSpacing.xxs,
                    VoxoraSpacing.xs,
                    VoxoraSpacing.xs,
                  ),
                  child: Text(
                    'WORKSPACE',
                    style: VoxoraTypography.monoSmall.copyWith(
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                for (var i = 0; i < destinations.length; i++)
                  _DrawerNavItem(
                    label: destinations[i].label,
                    icon: destinations[i].icon,
                    selected: i == currentIndex,
                    onTap: () => onSelectDestination(i),
                  ),
                _DrawerNavItem(
                  label: 'Practice',
                  icon: LucideIcons.repeat,
                  selected: false,
                  onTap: () => onOpenRoute(AppRoutes.practice),
                ),
                const SizedBox(height: VoxoraSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: VoxoraSpacing.sm),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    VoxoraSpacing.xs,
                    VoxoraSpacing.xxs,
                    VoxoraSpacing.xs,
                    VoxoraSpacing.xs,
                  ),
                  child: Text(
                    'ACCOUNT',
                    style: VoxoraTypography.monoSmall.copyWith(
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                _DrawerNavItem(
                  label: 'Profile',
                  icon: LucideIcons.user,
                  selected: false,
                  onTap: () => onOpenRoute(AppRoutes.profile),
                ),
                _DrawerNavItem(
                  label: 'Settings',
                  icon: LucideIcons.settings,
                  selected: false,
                  onTap: () => onOpenRoute(AppRoutes.settings),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: VoxoraSpacing.md,
              vertical: VoxoraSpacing.sm,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Build', style: VoxoraTypography.labelSmall),
                Text(
                  'v${AppConstants.version}',
                  style: VoxoraTypography.monoSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerNavItem extends StatelessWidget {
  const _DrawerNavItem({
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
    final foreground = selected
        ? VoxoraColors.onPrimary
        : VoxoraColors.textSecondary;
    final iconColor = selected
        ? VoxoraColors.onPrimary
        : VoxoraColors.textMuted;

    return Padding(
      padding: const EdgeInsets.only(bottom: VoxoraSpacing.xxs),
      child: Material(
        color: selected ? VoxoraColors.primary : Colors.transparent,
        borderRadius: VoxoraSpacing.borderRadiusSm,
        child: InkWell(
          onTap: onTap,
          borderRadius: VoxoraSpacing.borderRadiusSm,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: VoxoraSpacing.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(horizontal: VoxoraSpacing.sm),
            decoration: BoxDecoration(
              borderRadius: VoxoraSpacing.borderRadiusSm,
              border: Border.all(
                color: Colors.transparent,
                width: VoxoraSpacing.borderWidth,
              ),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: iconColor),
                const SizedBox(width: VoxoraSpacing.sm),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VoxoraTypography.bodyMedium.copyWith(
                      color: foreground,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                if (selected)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: VoxoraColors.onPrimary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
          height: 68,
          child: Stack(
            children: [
              // Slides to the current destination.
              AnimatedAlign(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                alignment: Alignment(
                  -1 + 2 * currentIndex / (destinations.length - 1),
                  -1,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / destinations.length,
                  child: Container(height: 3, color: VoxoraColors.primary),
                ),
              ),
              Row(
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
    final color = selected ? VoxoraColors.textPrimary : VoxoraColors.textMuted;

    return InkWell(
      onTap: onTap,
      splashColor: VoxoraColors.primary.withValues(alpha: 0.08),
      highlightColor: VoxoraColors.primary.withValues(alpha: 0.04),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: VoxoraSpacing.minTouchTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: VoxoraSpacing.xxs),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 21,
                color: selected ? VoxoraColors.primary : color,
              ),
              const SizedBox(height: VoxoraSpacing.xxs),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: VoxoraTypography.labelSmall.copyWith(
                  fontSize: 9.5,
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickSearchSheet extends StatefulWidget {
  const _QuickSearchSheet({
    required this.sessions,
    required this.isDemo,
    required this.onSelectSession,
    required this.onSelectMode,
  });

  final List<InterviewSessionRecord> sessions;
  final bool isDemo;
  final ValueChanged<String> onSelectSession;
  final ValueChanged<InterviewMode> onSelectMode;

  @override
  State<_QuickSearchSheet> createState() => _QuickSearchSheetState();
}

class _QuickSearchSheetState extends State<_QuickSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final matchedSessions = widget.sessions.where((session) {
      if (q.isEmpty) return true;
      return session.topic.toLowerCase().contains(q) ||
          session.id.toLowerCase().contains(q) ||
          session.mode.title.toLowerCase().contains(q);
    }).toList();

    final matchedModes = InterviewMode.values.where((mode) {
      if (q.isEmpty) return false;
      return mode.title.toLowerCase().contains(q);
    }).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: VoxoraSpacing.md,
          right: VoxoraSpacing.md,
          top: VoxoraSpacing.md,
          bottom: MediaQuery.viewInsetsOf(context).bottom + VoxoraSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Quick search',
                    style: VoxoraTypography.titleMedium,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(LucideIcons.x, size: 18),
                  tooltip: 'Close search',
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: VoxoraSpacing.sm),
            TextField(
              controller: _controller,
              autofocus: true,
              style: VoxoraTypography.bodyLarge,
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'Search sessions, IDs, or modes...',
                prefixIcon: Icon(LucideIcons.search, size: 18),
              ),
            ),
            const SizedBox(height: VoxoraSpacing.md),
            if (matchedSessions.isEmpty && matchedModes.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: VoxoraSpacing.lg),
                child: VoxoraEmptyState(
                  icon: LucideIcons.searchX,
                  title: 'No matching results',
                  message:
                      'Try another topic, mode, or session ID like VX-2041.',
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    if (matchedModes.isNotEmpty) ...[
                      Text('MODES', style: VoxoraTypography.monoSmall),
                      const SizedBox(height: VoxoraSpacing.xs),
                      for (final mode in matchedModes)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: const Icon(
                            LucideIcons.play,
                            size: 16,
                            color: VoxoraColors.primary,
                          ),
                          title: Text(
                            'Start ${mode.title}',
                            style: VoxoraTypography.bodyLarge.copyWith(
                              fontSize: 14,
                            ),
                          ),
                          onTap: () => widget.onSelectMode(mode),
                        ),
                      const SizedBox(height: VoxoraSpacing.sm),
                    ],
                    if (matchedSessions.isNotEmpty) ...[
                      Text(
                        widget.isDemo ? 'SAMPLE SESSIONS' : 'RECENT SESSIONS',
                        style: VoxoraTypography.monoSmall,
                      ),
                      const SizedBox(height: VoxoraSpacing.xs),
                      for (final session in matchedSessions)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: const Icon(
                            LucideIcons.fileText,
                            size: 16,
                            color: VoxoraColors.textMuted,
                          ),
                          title: Text(
                            session.topic,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: VoxoraTypography.bodyLarge.copyWith(
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${session.id} · ${session.mode.label}',
                            style: VoxoraTypography.monoSmall,
                          ),
                          trailing: Text(
                            VoxoraFormatters.score(session.overallScore),
                            style: VoxoraTypography.monoMedium,
                          ),
                          onTap: () => widget.onSelectSession(session.id),
                        ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NotificationsSheet extends StatelessWidget {
  const _NotificationsSheet({
    required this.notifications,
    required this.enabled,
  });

  final List<AppNotificationItem> notifications;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(VoxoraSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Notifications',
                    style: VoxoraTypography.titleMedium,
                  ),
                ),
                VoxoraBadge(
                  label:
                      '${notifications.where((n) => n.unread).length} unread',
                  tone: notifications.any((n) => n.unread)
                      ? VoxoraBadgeTone.accent
                      : VoxoraBadgeTone.neutral,
                  mono: true,
                ),
              ],
            ),
            const SizedBox(height: VoxoraSpacing.sm),
            if (!enabled)
              const VoxoraEmptyState(
                icon: LucideIcons.bellOff,
                title: 'Notifications are off',
                message: 'Turn them back on in Settings.',
              )
            else if (notifications.isEmpty)
              const VoxoraEmptyState(
                icon: LucideIcons.bellOff,
                title: 'All caught up',
                message:
                    'New feedback reports and milestones will appear here.',
              )
            else
              for (var i = 0; i < notifications.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: VoxoraSpacing.sm,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: notifications[i].unread
                                ? VoxoraColors.primary
                                : VoxoraColors.border,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: VoxoraSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    notifications[i].title,
                                    style: VoxoraTypography.titleMedium
                                        .copyWith(fontSize: 14),
                                  ),
                                ),
                                if (notifications[i].isSample) ...[
                                  const VoxoraBadge(label: 'Sample'),
                                  const SizedBox(width: VoxoraSpacing.xs),
                                ],
                                Text(
                                  notifications[i].timeAgo,
                                  style: VoxoraTypography.monoSmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: VoxoraSpacing.xxs),
                            Text(
                              notifications[i].body,
                              style: VoxoraTypography.bodyMedium.copyWith(
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < notifications.length - 1) const Divider(height: 1),
              ],
          ],
        ),
      ),
    );
  }
}
