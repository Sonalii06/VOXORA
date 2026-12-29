import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config/app_constants.dart';
import '../../../core/layout/voxora_breakpoints.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/services/interview_models.dart';
import '../../../core/widgets/dots/dot_glyph.dart';
import '../../../core/widgets/dots/dot_wave.dart';
import '../../../core/widgets/voxora_motion.dart';
import '../../../core/widgets/voxora_page.dart';
import '../../../core/widgets/voxora_telemetry_tile.dart';
import '../../../core/widgets/voxora_wordmark.dart';

/// Screens 01 to 03 — Landing, features, and how it works.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VoxoraColors.background,
      body: VoxoraPageBody(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= VoxoraBreakpoints.expanded;
            return SingleChildScrollView(
              padding: VoxoraBreakpoints.pageInsets(constraints.maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: VoxoraWordmark(),
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.go(AppRoutes.login),
                        child: const Text('Log in'),
                      ),
                    ],
                  ),
                  SizedBox(height: isWide ? 72 : VoxoraSpacing.xl),
                  _Hero(isWide: isWide),
                  SizedBox(height: isWide ? 56 : VoxoraSpacing.xxl),
                  _Exchange(isWide: isWide),
                  SizedBox(height: isWide ? 96 : 56),
                  const Text(
                    'An interviewer that listens.',
                    style: VoxoraTypography.displaySmall,
                  ),
                  const SizedBox(height: VoxoraSpacing.xl),
                  _Features(isWide: isWide),
                  SizedBox(height: isWide ? 96 : 56),
                  const _Formats(),
                  const SizedBox(height: VoxoraSpacing.xxxl),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.isWide});

  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Narrow enough that every word gets its own line.
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isWide ? 420 : 300),
          child: Text(
            AppConstants.tagline,
            style: VoxoraTypography.displayLarge.copyWith(
              fontSize: isWide ? 100 : 68,
              letterSpacing: isWide ? -5 : -3.2,
            ),
          ),
        ),
        const SizedBox(height: VoxoraSpacing.lg),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            'Practise vivas and placement interviews by speaking, and find '
            'out exactly what to improve.',
            style: VoxoraTypography.bodyLarge.copyWith(
              fontSize: 17,
              color: VoxoraColors.textSecondary,
            ),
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
    if (isWide) {
      return Row(
        children: [
          Expanded(flex: 6, child: Reveal(child: copy)),
          const SizedBox(width: VoxoraSpacing.xxl),
          const Expanded(flex: 7, child: DotWaveReveal(height: 380, pitch: 13)),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DotWaveReveal(height: 120, pitch: 9),
        const SizedBox(height: VoxoraSpacing.xl),
        Reveal(child: copy),
      ],
    );
  }
}

/// What a follow-up sounds like, instead of a claim about it.
class _Exchange extends StatelessWidget {
  const _Exchange({required this.isWide});

  final bool isWide;

  static const List<(bool, String)> _lines = [
    (true, 'What does the TLB do?'),
    (false, 'It caches page table entries, so most lookups skip memory.'),
    (true, 'So what has to happen to it on a context switch?'),
  ];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('An example', style: VoxoraTypography.bodySmall),
      for (final (isVoxora, line) in _lines)
        Padding(
          padding: EdgeInsets.only(
            top: VoxoraSpacing.md,
            left: isVoxora ? 0 : (isWide ? 120 : VoxoraSpacing.xl),
          ),
          child: Text(
            line,
            semanticsLabel: '${isVoxora ? 'VOXORA' : 'You'}: $line',
            style: VoxoraTypography.headlineMedium.copyWith(
              fontSize: isWide ? 34 : 24,
              color: isVoxora ? VoxoraColors.primary : VoxoraColors.textPrimary,
            ),
          ),
        ),
    ],
  );
}

class _Features extends StatelessWidget {
  const _Features({required this.isWide});

  static const List<(String, String)> _items = [
    (
      'Answer out loud',
      'Questions are spoken to you, and you reply in your own voice.',
    ),
    (
      'Follow-ups that listen',
      'The next question depends on what you just said.',
    ),
    (
      'About your own work',
      'Add your resume or a GitHub repository and defend what is in it.',
    ),
    (
      'Feedback on every answer',
      'Six scored criteria, with a stronger version of each answer.',
    ),
  ];

  final bool isWide;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (index, (title, text)) in _items.indexed)
          DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: VoxoraColors.border)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: VoxoraSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: isWide ? 120 : 52,
                    child: Text(
                      '0${index + 1}',
                      style: VoxoraTypography.monoDisplay.copyWith(
                        fontSize: 28,
                        color: VoxoraColors.primary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Flex(
                      direction: isWide ? Axis.horizontal : Axis.vertical,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: isWide ? 340 : null,
                          child: Text(
                            title,
                            style: VoxoraTypography.headlineMedium.copyWith(
                              fontSize: 22,
                            ),
                          ),
                        ),
                        const SizedBox(height: VoxoraSpacing.xxs),
                        Flexible(
                          flex: isWide ? 1 : 0,
                          fit: FlexFit.loose,
                          child: Text(text, style: VoxoraTypography.bodyMedium),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const Divider(height: 1),
      ],
    );
  }
}

/// The four interview types, drawn as glyphs.
class _Formats extends StatelessWidget {
  const _Formats();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Four kinds of round', style: VoxoraTypography.displaySmall),
      const SizedBox(height: VoxoraSpacing.lg),
      LayoutBuilder(
        builder: (context, constraints) => VoxoraStatStrip(
          perRow: constraints.maxWidth >= VoxoraBreakpoints.medium ? 4 : 2,
          tiles: [
            for (final mode in InterviewMode.values)
              Padding(
                padding: const EdgeInsets.all(VoxoraSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DotGlyph(DotGlyphShape.forMode(mode), pitch: 6),
                    const SizedBox(height: VoxoraSpacing.xl),
                    Text(mode.title, style: VoxoraTypography.titleMedium),
                  ],
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
