import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/layout/voxora_breakpoints.dart';
import '../../../../core/services/interview_models.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/voxora_badge.dart';
import '../../../../core/widgets/voxora_card.dart';

/// One history entry: stacked on phones, a single aligned row when wide.
class SessionHistoryCard extends StatelessWidget {
  const SessionHistoryCard({
    super.key,
    required this.session,
    required this.onTap,
  });

  final InterviewSessionRecord session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      padding: const EdgeInsets.all(VoxoraSpacing.md),
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            Expanded(
              child: constraints.maxWidth >= VoxoraBreakpoints.medium
                  ? _WideDetails(session: session)
                  : _CompactDetails(session: session),
            ),
            const SizedBox(width: VoxoraSpacing.sm),
            Text(
              VoxoraFormatters.score(session.overallScore),
              style: VoxoraTypography.monoDisplay.copyWith(
                fontSize: 28,
                color: session.isScored
                    ? VoxoraColors.textPrimary
                    : VoxoraColors.textMuted,
              ),
            ),
            const SizedBox(width: VoxoraSpacing.xxs),
            const Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: VoxoraColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactDetails extends StatelessWidget {
  const _CompactDetails({required this.session});

  final InterviewSessionRecord session;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Topic(session.topic),
        const SizedBox(height: VoxoraSpacing.xs),
        Wrap(
          spacing: VoxoraSpacing.xs,
          runSpacing: VoxoraSpacing.xxs,
          children: [
            VoxoraBadge(label: session.mode.label),
            _StatusBadge(session: session),
          ],
        ),
        const SizedBox(height: VoxoraSpacing.xs),
        Text(
          '${VoxoraFormatters.shortDate(session.completedAt)} · '
          '${VoxoraFormatters.durationLabel(session.duration)}',
          style: VoxoraTypography.bodySmall,
        ),
        const SizedBox(height: 2),
        Text(session.id, style: VoxoraTypography.monoSmall),
      ],
    );
  }
}

class _WideDetails extends StatelessWidget {
  const _WideDetails({required this.session});

  final InterviewSessionRecord session;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Topic(session.topic),
              const SizedBox(height: 2),
              Text(session.id, style: VoxoraTypography.monoSmall),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: VoxoraBadge(label: session.mode.label),
          ),
        ),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                VoxoraFormatters.shortDate(session.completedAt),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: VoxoraTypography.bodyMedium.copyWith(fontSize: 13),
              ),
              Text(
                VoxoraFormatters.durationLabel(session.duration),
                style: VoxoraTypography.monoSmall,
              ),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: _StatusBadge(session: session),
          ),
        ),
      ],
    );
  }
}

class _Topic extends StatelessWidget {
  const _Topic(this.topic);

  final String topic;

  @override
  Widget build(BuildContext context) {
    return Text(
      topic,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: VoxoraTypography.titleMedium.copyWith(fontSize: 16),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.session});

  final InterviewSessionRecord session;

  @override
  Widget build(BuildContext context) {
    return switch (session.status) {
      SessionStatus.completed => VoxoraBadge(
        label: session.status.label,
        icon: LucideIcons.circleCheck,
        tone: VoxoraBadgeTone.success,
      ),
      SessionStatus.partial => VoxoraBadge(
        label:
            '${session.status.label} '
            '${session.questionsAnswered}/${session.totalQuestions}',
        icon: LucideIcons.circleDashed,
        tone: VoxoraBadgeTone.warning,
      ),
      SessionStatus.inProgress => VoxoraBadge(
        label: session.status.label,
        icon: LucideIcons.play,
        tone: VoxoraBadgeTone.accent,
      ),
      SessionStatus.notScored => VoxoraBadge(label: session.status.label),
    };
  }
}
