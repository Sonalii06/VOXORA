import 'package:material_ui/material_ui.dart';

import '../../../../core/services/interview_models.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/voxora_badge.dart';
import '../../../../core/widgets/voxora_card.dart';

/// Topic, score, and recorded facts for one session.
class SessionOverviewCard extends StatelessWidget {
  const SessionOverviewCard({super.key, required this.session});

  final InterviewSessionRecord session;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  session.topic,
                  style: VoxoraTypography.headlineMedium,
                ),
              ),
              const SizedBox(width: VoxoraSpacing.sm),
              Text(
                VoxoraFormatters.score(session.overallScore),
                semanticsLabel: session.isScored
                    ? 'Overall score ${session.overallScore} percent'
                    : 'Not scored',
                style: VoxoraTypography.monoDisplay,
              ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.xs),
          Wrap(
            spacing: VoxoraSpacing.xs,
            runSpacing: VoxoraSpacing.xs,
            children: [
              VoxoraBadge(label: session.mode.title),
              VoxoraBadge(label: session.difficulty.label),
              VoxoraBadge(
                label: session.status.label,
                tone: switch (session.status) {
                  SessionStatus.completed => VoxoraBadgeTone.success,
                  SessionStatus.partial => VoxoraBadgeTone.warning,
                  _ => VoxoraBadgeTone.neutral,
                },
              ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.sm),
          Text(
            '${VoxoraFormatters.shortDate(session.completedAt)} · '
            '${VoxoraFormatters.durationLabel(session.duration)} · '
            '${session.questionsAnswered} of ${session.totalQuestions} answered',
            style: VoxoraTypography.bodySmall,
          ),
          const SizedBox(height: 2),
          Text(session.id, style: VoxoraTypography.monoSmall),
          if (session.summary.isNotEmpty) ...[
            const SizedBox(height: VoxoraSpacing.md),
            Text(session.summary, style: VoxoraTypography.bodyMedium),
          ],
        ],
      ),
    );
  }
}
