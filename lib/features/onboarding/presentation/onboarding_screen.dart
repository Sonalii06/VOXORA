import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config/app_constants.dart';
import '../../../core/layout/voxora_breakpoints.dart';
import '../../../core/services/profile_repository.dart';
import '../../../core/state/user_profile_controller.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../auth/presentation/widgets/auth_layout.dart';
import '../../profile/presentation/widgets/profile_form.dart';
import '../application/onboarding_controller.dart';

/// Screen 06 — Student Profile Setup, continuing to resume upload (07).
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> save(UserProfile profile) async {
      await ref.read(userProfileProvider.notifier).save(profile);
      await ref.read(onboardingSeenProvider.notifier).markSeen();
      if (!context.mounted) return;
      context.go(AppRoutes.home);
      context.push(AppRoutes.resume);
    }

    Future<void> skip() async {
      await ref.read(onboardingSeenProvider.notifier).markSeen();
      if (context.mounted) context.go(AppRoutes.home);
    }

    return Scaffold(
      backgroundColor: VoxoraColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: VoxoraBreakpoints.pageInsets(
              constraints.maxWidth,
              maxContentWidth: 720,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const VoxoraWordmark(),
                const SizedBox(height: VoxoraSpacing.xl),
                const Text(
                  "Let's get to know you",
                  style: VoxoraTypography.headlineMedium,
                ),
                const SizedBox(height: VoxoraSpacing.xxs),
                const Text(
                  'Only your name is needed. You can change this any time.',
                  style: VoxoraTypography.bodyMedium,
                ),
                const SizedBox(height: VoxoraSpacing.lg),
                ProfileForm(
                  initialProfile: const UserProfile(),
                  onSave: save,
                  onCancel: skip,
                  cancelLabel: 'Skip for now',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
