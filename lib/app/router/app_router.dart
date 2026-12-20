import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/layout/app_shell.dart';
import '../../core/widgets/route_placeholder.dart';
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
                builder: (context, state) => const RoutePlaceholder(
                  title: 'Home',
                  routePath: AppRoutes.home,
                  icon: LucideIcons.house,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.setup,
                builder: (context, state) => const RoutePlaceholder(
                  title: 'Session Setup',
                  routePath: AppRoutes.setup,
                  icon: LucideIcons.slidersHorizontal,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                builder: (context, state) => const RoutePlaceholder(
                  title: 'Session History',
                  routePath: AppRoutes.history,
                  icon: LucideIcons.history,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const RoutePlaceholder(
                  title: 'Profile & Settings',
                  routePath: AppRoutes.profile,
                  icon: LucideIcons.user,
                ),
              ),
            ],
          ),
        ],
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
            icon: LucideIcons.barChart2,
            showBackBar: true,
          );
        },
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
