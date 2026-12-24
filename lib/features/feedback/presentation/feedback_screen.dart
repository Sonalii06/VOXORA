import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config/app_constants.dart';
import '../../../core/layout/voxora_breakpoints.dart';
import '../../../core/mock/mock_services.dart';
import '../../../core/services/interview_models.dart';
import '../../../core/state/session_history_controller.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/widgets/voxora_back_button.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_empty_state.dart';
import '../../../core/widgets/voxora_feedback.dart';
import '../../../core/widgets/voxora_notice.dart';
import '../../../core/widgets/voxora_skeleton_box.dart';
import 'widgets/answer_review_section.dart';
import 'widgets/evaluation_sections.dart';
import 'widgets/not_scored_card.dart';
import 'widgets/session_overview_card.dart';
import '../../../core/widgets/voxora_page.dart';

/// Feedback report for one recorded session.
///
/// Shows only what the stored [InterviewSessionRecord] contains. Missing parts
/// of an evaluation are reported as missing, never filled in.
class FeedbackScreen extends ConsumerWidget {
  const FeedbackScreen({super.key, required this.sessionId});

  final String sessionId;

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    InterviewSessionRecord session,
  ) async {
    final confirmed = await showVoxoraConfirmDialog(
      context,
      title: 'Delete this interview?',
      message:
          'Its answers, feedback, and score are permanently deleted, and '
          'your averages are recalculated.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !context.mounted) return;
    final records = ref.read(sessionRecordsProvider.notifier);
    try {
      context.go(AppRoutes.history);
      await records.deleteSession(session.id);
    } catch (_) {
      // History reloads and still lists the interview.
      ref.invalidate(sessionRecordsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(sessionByIdProvider(sessionId));

    return Scaffold(
      backgroundColor: VoxoraColors.background,
      appBar: AppBar(
        leading: const VoxoraBackButton(),
        title: const Text(
          'Feedback report',
          style: VoxoraTypography.titleLarge,
        ),
        actions: [
          if (sessionAsync.value case final session?)
            IconButton(
              onPressed: () => _delete(context, ref, session),
              icon: const Icon(LucideIcons.trash2, size: 18),
              tooltip: 'Delete interview',
            ),
        ],
      ),
      body: VoxoraPageBody(
        child: sessionAsync.when(
          loading: () => const _FeedbackLoadingState(),
          error: (error, _) => VoxoraEmptyState(
            icon: LucideIcons.circleAlert,
            title: 'Could not load this report',
            message: 'Your session records are unavailable right now.',
            action: VoxoraButton(
              label: 'Retry',
              icon: LucideIcons.refreshCw,
              onPressed: () => ref.invalidate(sessionRecordsProvider),
            ),
          ),
          data: (session) => session == null
              ? _SessionNotFoundState(sessionId: sessionId)
              : _FeedbackContent(session: session),
        ),
      ),
    );
  }
}

class _FeedbackContent extends ConsumerWidget {
  const _FeedbackContent({required this.session});

  final InterviewSessionRecord session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Interviews practised in demo mode are the user's own, not samples.
    final isSample =
        ref.watch(sessionHistoryRepositoryProvider).isDemo && session.isScored;

    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: VoxoraBreakpoints.pageInsets(
          constraints.maxWidth,
          maxContentWidth: 760,
        ),
        children: [
          if (isSample) ...[
            const VoxoraNotice(
              message:
                  'Sample session. This feedback was written for the demo and '
                  'is not an evaluation of you.',
            ),
            const SizedBox(height: VoxoraSpacing.md),
          ],
          SessionOverviewCard(session: session),
          const SizedBox(height: VoxoraSpacing.md),
          if (!session.isScored)
            NotScoredCard(session: session)
          else ...[
            RubricSection(rubric: session.rubric),
            const SizedBox(height: VoxoraSpacing.md),
            FeedbackNotesSection(
              title: 'Strengths',
              icon: LucideIcons.circleCheck,
              color: VoxoraColors.success,
              notes: session.strengths,
              emptyMessage: 'No strengths were recorded.',
            ),
            const SizedBox(height: VoxoraSpacing.md),
            FeedbackNotesSection(
              title: 'Focus areas',
              icon: LucideIcons.target,
              color: VoxoraColors.warning,
              notes: session.improvements,
              emptyMessage: 'No focus areas were recorded.',
            ),
          ],
          const SizedBox(height: VoxoraSpacing.lg),
          if (session.answers.isNotEmpty)
            AnswerReviewSection(
              answers: session.answers,
              isScored: session.isScored,
            )
          else
            TranscriptSection(transcript: session.transcript),
          if (session.isScored) ...[
            const SizedBox(height: VoxoraSpacing.lg),
            VoxoraButton(
              label: 'Practise again',
              icon: LucideIcons.mic,
              expand: true,
              onPressed: () =>
                  context.go(AppRoutes.setupWithMode(session.mode.name)),
            ),
          ],
          const SizedBox(height: VoxoraSpacing.md),
        ],
      ),
    );
  }
}

class _SessionNotFoundState extends StatelessWidget {
  const _SessionNotFoundState({required this.sessionId});

  final String sessionId;

  @override
  Widget build(BuildContext context) {
    return VoxoraEmptyState(
      icon: LucideIcons.searchX,
      title: 'Session not found',
      message: 'There is no recorded session with the ID $sessionId.',
      action: VoxoraButton(
        label: 'Open history',
        icon: LucideIcons.history,
        onPressed: () => context.go(AppRoutes.history),
      ),
    );
  }
}

class _FeedbackLoadingState extends StatelessWidget {
  const _FeedbackLoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: VoxoraSpacing.screenInsets,
      children: const [
        VoxoraSkeletonBox(height: 160),
        SizedBox(height: VoxoraSpacing.md),
        VoxoraSkeletonBox(height: 240),
        SizedBox(height: VoxoraSpacing.md),
        VoxoraSkeletonBox(height: 140),
      ],
    );
  }
}
