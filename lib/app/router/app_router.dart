import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/layout/app_shell.dart';
import '../../core/widgets/route_placeholder.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../config/app_constants.dart';

/// Application [GoRouter] exposed via Riverpod for testability and future guards.
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.setup,
                builder: (context, state) {
                  final mode = state.uri.queryParameters['mode'];
                  return RoutePlaceholder(
                    title: 'New Interview',
                    routePath: mode == null
                        ? AppRoutes.setup
                        : AppRoutes.setupWithMode(mode),
                    icon: LucideIcons.circlePlus,
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                builder: (context, state) => const RoutePlaceholder(
                  title: 'History',
                  routePath: AppRoutes.history,
                  icon: LucideIcons.history,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.performance,
                builder: (context, state) => const RoutePlaceholder(
                  title: 'Performance',
                  routePath: AppRoutes.performance,
                  icon: LucideIcons.trendingUp,
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.resume,
        builder: (context, state) => const RoutePlaceholder(
          title: 'Resume Upload',
          routePath: AppRoutes.resume,
          icon: LucideIcons.fileText,
          showBackBar: true,
        ),
      ),
      GoRoute(
        path: AppRoutes.repository,
        builder: (context, state) => const RoutePlaceholder(
          title: 'Repository Upload',
          routePath: AppRoutes.repository,
          icon: LucideIcons.gitBranch,
          showBackBar: true,
        ),
      ),
      GoRoute(
        path: AppRoutes.preferences,
        builder: (context, state) => const RoutePlaceholder(
          title: 'Interview Preferences',
          routePath: AppRoutes.preferences,
          icon: LucideIcons.slidersHorizontal,
          showBackBar: true,
        ),
      ),
      GoRoute(
        path: AppRoutes.briefing,
        builder: (context, state) => const RoutePlaceholder(
          title: 'Interview Briefing',
          routePath: AppRoutes.briefing,
          icon: LucideIcons.clipboardCheck,
          showBackBar: true,
        ),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const RoutePlaceholder(
          title: 'Profile',
          routePath: AppRoutes.profile,
          icon: LucideIcons.user,
          showBackBar: true,
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const RoutePlaceholder(
          title: 'Settings',
          routePath: AppRoutes.settings,
          icon: LucideIcons.settings,
          showBackBar: true,
        ),
      ),
      GoRoute(
        path: AppRoutes.interview,
        builder: (context, state) => const RoutePlaceholder(
          title: 'Live Voice Interview',
          routePath: AppRoutes.interview,
          icon: LucideIcons.mic,
          showBackBar: true,
        ),
      ),
      GoRoute(
        path: '${AppRoutes.feedback}/:sessionId',
        builder: (context, state) {
          final sessionId = state.pathParameters['sessionId'] ?? 'unknown';
          return RoutePlaceholder(
            title: 'Feedback Report',
            routePath: AppRoutes.feedbackFor(sessionId),
            icon: LucideIcons.chartBar,
            showBackBar: true,
          );
        },
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
