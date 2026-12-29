import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/layout/app_shell.dart';
import '../../core/mock/mock_services.dart';
import '../../core/state/auth_controller.dart';
import '../../core/state/user_profile_controller.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/feedback/presentation/feedback_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/interview/presentation/briefing_screen.dart';
import '../../features/interview/presentation/live_interview_screen.dart';
import '../../features/onboarding/application/onboarding_controller.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/performance/presentation/performance_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/setup/presentation/new_interview_screen.dart';
import '../../features/setup/presentation/preferences_screen.dart';
import '../../features/setup/presentation/repository_screen.dart';
import '../../features/setup/presentation/resume_upload_screen.dart';
import '../config/app_constants.dart';
import '../../features/practice/presentation/practice_screen.dart';
import '../../features/legal/presentation/legal_screen.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/widgets/voxora_button.dart';
import '../../core/widgets/voxora_empty_state.dart';

/// Application [GoRouter] exposed via Riverpod for testability and future guards.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref
    ..onDispose(refresh.dispose)
    ..listen(authSessionProvider, (_, _) => refresh.value++);
  if (ref.watch(authRepositoryProvider).isEnabled) {
    // First-run setup depends on these; demo mode never redirects to it.
    ref
      ..listen(userProfileProvider, (_, _) => refresh.value++)
      ..listen(onboardingSeenProvider, (_, _) => refresh.value++);
  }

  final router = GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: refresh,
    redirect: (context, state) => _redirect(ref, state.matchedLocation),
    errorBuilder: (context, state) => Scaffold(
      body: SafeArea(
        child: VoxoraEmptyState(
          icon: LucideIcons.mapPinOff,
          title: 'This page does not exist',
          message: 'The link may be old or mistyped.',
          action: VoxoraButton(
            label: 'Go to the start',
            onPressed: () => context.go(AppRoutes.home),
          ),
        ),
      ),
    ),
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
                  return NewInterviewScreen(initialMode: mode);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.performance,
                builder: (context, state) => const PerformanceScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      for (final (path, mode) in const [
        (AppRoutes.login, AuthMode.login),
        (AppRoutes.signup, AuthMode.signup),
        (AppRoutes.forgotPassword, AuthMode.forgotPassword),
        (AppRoutes.newPassword, AuthMode.newPassword),
      ])
        GoRoute(
          path: path,
          builder: (context, state) =>
              AuthScreen(key: ValueKey(mode), mode: mode),
        ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.practice,
        builder: (context, state) => const PracticeScreen(),
      ),
      for (final (path, document) in const [
        (AppRoutes.privacy, LegalDocument.privacy),
        (AppRoutes.terms, LegalDocument.terms),
      ])
        GoRoute(
          path: path,
          builder: (context, state) => LegalScreen(document: document),
        ),
      GoRoute(
        path: AppRoutes.resume,
        builder: (context, state) => const ResumeUploadScreen(),
      ),
      GoRoute(
        path: AppRoutes.repository,
        builder: (context, state) => const RepositoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.preferences,
        builder: (context, state) => const PreferencesScreen(),
      ),
      GoRoute(
        path: AppRoutes.briefing,
        builder: (context, state) => const BriefingScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.interview,
        builder: (context, state) => LiveInterviewScreen(
          sessionId: state.uri.queryParameters['session'],
        ),
      ),
      GoRoute(
        path: '${AppRoutes.feedback}/:sessionId',
        builder: (context, state) {
          final sessionId = state.pathParameters['sessionId'] ?? '';
          return FeedbackScreen(sessionId: sessionId);
        },
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});

/// Sends users to the pages that match their sign-in state.
String? _redirect(Ref ref, String location) {
  if (AppRoutes.public.contains(location)) return null;
  final isSignedOutPage = AppRoutes.signedOut.contains(location);
  if (!ref.read(authRepositoryProvider).isEnabled) {
    return isSignedOutPage || location == AppRoutes.newPassword
        ? AppRoutes.home
        : null;
  }
  final session = ref.read(authSessionProvider);
  if (session.user == null) {
    return isSignedOutPage ? null : AppRoutes.welcome;
  }
  if (session.isRecoveringPassword) return AppRoutes.newPassword;
  if (isSignedOutPage || location == AppRoutes.newPassword) {
    return AppRoutes.home;
  }
  if (location == AppRoutes.home &&
      ref.read(onboardingSeenProvider).value == false &&
      (ref.read(userProfileProvider).value?.isEmpty ?? false)) {
    return AppRoutes.onboarding;
  }
  return null;
}
