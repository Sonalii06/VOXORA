import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config/app_constants.dart';
import '../../../core/layout/voxora_breakpoints.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_card.dart';
import 'widgets/auth_layout.dart';

/// Screens 01 to 03 — Landing, features, and how it works.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const List<(IconData, String, String)> _features = [
    (
      LucideIcons.mic,
      'Answer out loud',
      'Questions are spoken to you, and you reply in your own voice.',
    ),
    (
      LucideIcons.gitMerge,
      'Follow-ups that listen',
      'The next question depends on what you just said.',
    ),
    (
      LucideIcons.fileText,
      'About your own work',
      'Add your resume or a GitHub repository and defend what is in it.',
    ),
    (
      LucideIcons.clipboardCheck,
      'Feedback on every answer',
      'Six scored criteria, with a stronger version of each answer.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VoxoraColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= VoxoraBreakpoints.expanded;
            final intro = _Intro(isWide: isWide);
            const features = _Features(features: _features);
            return SingleChildScrollView(
              padding: VoxoraBreakpoints.pageInsets(constraints.maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const VoxoraWordmark(),
                      const Spacer(),
                      TextButton(
                        onPressed: () => context.go(AppRoutes.login),
                        child: const Text('Log in'),
                      ),
                    ],
                  ),
                  SizedBox(
                    height: isWide ? VoxoraSpacing.xxxl * 2 : VoxoraSpacing.xxl,
                  ),
                  if (isWide)
                    Row(
                      children: [
                        Expanded(child: intro),
                        const SizedBox(width: VoxoraSpacing.xxxl),
                        const Expanded(child: features),
                      ],
                    )
                  else ...[
                    intro,
                    const SizedBox(height: VoxoraSpacing.xxl),
                    features,
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.isWide});

  final bool isWide;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppConstants.tagline,
          style: VoxoraTypography.displaySmall.copyWith(
            fontSize: isWide ? 52 : 38,
            height: 1.1,
            letterSpacing: -1.2,
          ),
        ),
        const SizedBox(height: VoxoraSpacing.md),
        Text(
          'Practise vivas and placement interviews by speaking, and find out '
          'exactly what to improve.',
          style: VoxoraTypography.bodyLarge.copyWith(
            fontSize: 17,
            color: VoxoraColors.textSecondary,
          ),
        ),
        const SizedBox(height: VoxoraSpacing.xl),
        VoxoraButton(
          label: 'Create your account',
          icon: LucideIcons.arrowRight,
          expand: !isWide,
          onPressed: () => context.go(AppRoutes.signup),
        ),
      ],
    );
  }
}

class _Features extends StatelessWidget {
  const _Features({required this.features});

  final List<(IconData, String, String)> features;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      level: VoxoraSurfaceLevel.surface,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (index, (icon, title, text)) in features.indexed) ...[
            if (index > 0) const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(VoxoraSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 18, color: VoxoraColors.primary),
                  const SizedBox(width: VoxoraSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: VoxoraTypography.titleMedium),
                        const SizedBox(height: 2),
                        Text(text, style: VoxoraTypography.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
