import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config/app_constants.dart';
import '../../../core/layout/voxora_breakpoints.dart';
import '../../../core/mock/mock_services.dart';
import '../../../core/services/interview_models.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/voxora_back_button.dart';
import '../../../core/widgets/voxora_badge.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_card.dart';
import '../../../core/widgets/voxora_notice.dart';
import '../../../core/widgets/voxora_section_header.dart';
import '../../setup/application/repository_controller.dart';
import '../../setup/application/resume_upload_controller.dart';
import '../../setup/application/session_setup_controller.dart';
import 'widgets/microphone_check.dart';
import '../../../core/widgets/voxora_page.dart';
import '../../../core/widgets/dots/dot_glyph.dart';
import '../../../core/state/consent_controller.dart';
import '../../../core/widgets/voxora_consent.dart';

/// Screen 17 — Interview Briefing and microphone readiness check.
class BriefingScreen extends ConsumerWidget {
  const BriefingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setup = ref.watch(sessionSetupProvider);
    final isDemo = ref.watch(interviewEngineProvider).isDemo;
    final hasConsent = isDemo || (ref.watch(consentProvider).value ?? false);

    return Scaffold(
      backgroundColor: VoxoraColors.background,
      appBar: AppBar(
        leading: const VoxoraBackButton(),
        title: const Text('Ready check', style: VoxoraTypography.titleLarge),
      ),
      body: VoxoraPageBody(
        child: LayoutBuilder(
          builder: (context, constraints) => ListView(
            padding: VoxoraBreakpoints.pageInsets(
              constraints.maxWidth,
              maxContentWidth: 720,
            ),
            children: [
              if (isDemo) ...[
                const VoxoraNotice(
                  message:
                      'Demo mode: fixed practice questions, and your answers '
                      'are not scored.',
                ),
                const SizedBox(height: VoxoraSpacing.md),
              ],
              _SummaryCard(setup: setup),
              const SizedBox(height: VoxoraSpacing.md),
              const MicrophoneCheck(),
              const SizedBox(height: VoxoraSpacing.md),
              _ExpectationsCard(setup: setup),
              const SizedBox(height: VoxoraSpacing.lg),
              if (!hasConsent) ...[
                VoxoraConsentTile(
                  text:
                      'I agree that my microphone is used while I answer, and '
                      'that my answers are sent to Google Gemini to be marked.',
                  value: false,
                  onChanged: (_) => ref.read(consentProvider.notifier).agree(),
                ),
                const SizedBox(height: VoxoraSpacing.md),
              ],
              VoxoraButton(
                label: 'Start interview',
                icon: LucideIcons.play,
                expand: true,
                onPressed: hasConsent
                    ? () => context.go(AppRoutes.interview)
                    : null,
              ),
              const SizedBox(height: VoxoraSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends ConsumerWidget {
  const _SummaryCard({required this.setup});

  final SessionConfiguration setup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resume = ref.watch(activeResumeProvider);
    final repository = ref.watch(activeRepositoryProvider).value;
    return VoxoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(setup.topic, style: VoxoraTypography.displaySmall),
              ),
              const SizedBox(width: VoxoraSpacing.md),
              DotGlyph(DotGlyphShape.forMode(setup.mode), pitch: 6),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.xs),
          Text(
            '${setup.mode.title} · ${setup.difficulty.label} · '
            '${setup.targetQuestions} questions · up to '
            '${VoxoraFormatters.durationLabel(setup.targetDuration)}',
            style: VoxoraTypography.bodyMedium,
          ),
          const SizedBox(height: VoxoraSpacing.md),
          Wrap(
            spacing: VoxoraSpacing.xs,
            runSpacing: VoxoraSpacing.xs,
            children: [
              if (setup.followUpProbing) const VoxoraBadge(label: 'Follow-ups'),
              if (setup.pressureMode)
                const VoxoraBadge(
                  label: 'Pressure timer',
                  tone: VoxoraBadgeTone.warning,
                  icon: LucideIcons.timer,
                ),
              if (setup.allowHints) const VoxoraBadge(label: 'Hints'),
              if (setup.useResumeContext && resume != null && !resume.isSample)
                const VoxoraBadge(label: 'Uses your resume'),
              if (setup.mode == InterviewMode.projectDefence &&
                  repository != null)
                VoxoraBadge(label: repository.fullName),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExpectationsCard extends StatelessWidget {
  const _ExpectationsCard({required this.setup});

  final SessionConfiguration setup;

  @override
  Widget build(BuildContext context) {
    final steps = [
      'Each question is read aloud. Then it is your turn to speak.',
      'Check what was heard, fix any mistakes, and submit.',
      if (setup.pressureMode)
        'Each answer is timed and sent automatically when time runs out.',
      'You can pause, type, or skip whenever you need to.',
    ];
    return VoxoraCard(
      level: VoxoraSurfaceLevel.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const VoxoraSectionHeader(title: 'How it works'),
          for (final (index, step) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(top: VoxoraSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '0${index + 1}',
                    style: VoxoraTypography.monoMedium.copyWith(
                      color: VoxoraColors.primary,
                    ),
                  ),
                  const SizedBox(width: VoxoraSpacing.sm),
                  Expanded(
                    child: Text(step, style: VoxoraTypography.bodyMedium),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
