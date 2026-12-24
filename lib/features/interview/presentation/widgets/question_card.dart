import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/services/interview_engine.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/widgets/voxora_badge.dart';
import '../../../../core/widgets/voxora_card.dart';

/// The interviewer's current question.
class QuestionCard extends StatelessWidget {
  const QuestionCard({
    super.key,
    required this.question,
    required this.isSpeaking,
    this.hint,
    this.onShowHint,
    this.onRepeat,
  });

  final InterviewQuestion question;
  final bool isSpeaking;
  final String? hint;
  final VoidCallback? onShowHint;
  final VoidCallback? onRepeat;

  @override
  Widget build(BuildContext context) {
    final visibleHint = hint;
    return VoxoraCard(
      borderColor: isSpeaking ? VoxoraColors.primaryBorder : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (question.isFollowUp) ...[
            const VoxoraBadge(
              label: 'Follow-up',
              tone: VoxoraBadgeTone.accent,
              icon: LucideIcons.gitMerge,
            ),
            const SizedBox(height: VoxoraSpacing.sm),
          ],
          Semantics(
            liveRegion: true,
            child: Text(
              question.text,
              style: VoxoraTypography.titleLarge.copyWith(
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (visibleHint != null) ...[
            const SizedBox(height: VoxoraSpacing.md),
            Text('Hint: $visibleHint', style: VoxoraTypography.bodyMedium),
          ],
          if (onShowHint != null || onRepeat != null) ...[
            const SizedBox(height: VoxoraSpacing.xs),
            Wrap(
              children: [
                if (onRepeat != null)
                  TextButton.icon(
                    onPressed: onRepeat,
                    icon: const Icon(LucideIcons.volume2, size: 16),
                    label: const Text('Hear again'),
                  ),
                if (onShowHint != null)
                  TextButton.icon(
                    onPressed: onShowHint,
                    icon: const Icon(LucideIcons.lightbulb, size: 16),
                    label: const Text('Show hint'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
