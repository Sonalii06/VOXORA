import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../application/live_interview_controller.dart';
import '../../../../core/widgets/dots/dot_meters.dart';

/// Topic, clock, and question progress above a live interview.
class InterviewHeader extends StatelessWidget {
  const InterviewHeader({
    super.key,
    required this.state,
    required this.onClose,
  });

  final LiveInterviewState state;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final configuration = state.progress?.configuration;
    final question = state.question;
    final total = configuration?.targetQuestions ?? 0;

    return ColoredBox(
      color: VoxoraColors.background,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              VoxoraSpacing.xxs,
              VoxoraSpacing.xs,
              VoxoraSpacing.md,
              VoxoraSpacing.xs,
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: onClose,
                  icon: const Icon(LucideIcons.x, size: 20),
                  tooltip: 'Leave interview',
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        configuration?.topic ?? 'Live interview',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: VoxoraTypography.titleMedium,
                      ),
                      if (question != null)
                        Text(
                          'Question ${question.position} of $total',
                          style: VoxoraTypography.bodySmall,
                        ),
                    ],
                  ),
                ),
                if (configuration != null)
                  Text(
                    '${VoxoraFormatters.timer(state.elapsed)} / '
                    '${VoxoraFormatters.timer(configuration.targetDuration)}',
                    style: VoxoraTypography.monoSmall.copyWith(
                      color: state.elapsed >= configuration.targetDuration
                          ? VoxoraColors.warning
                          : VoxoraColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          DotMeter(
            height: 4,
            segments: total == 0 ? null : total,
            value: total == 0
                ? 0
                : (state.progress?.answers.length ?? 0) / total,
          ),
        ],
      ),
    );
  }
}
