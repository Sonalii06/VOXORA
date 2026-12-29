import 'package:material_ui/material_ui.dart';

import '../../../../core/services/interview_models.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/voxora_badge.dart';
import '../../../../core/widgets/voxora_card.dart';
import '../../../../core/widgets/voxora_section_header.dart';

/// Screen 21 — feedback for each answer in turn.
class AnswerReviewSection extends StatelessWidget {
  const AnswerReviewSection({
    super.key,
    required this.answers,
    required this.isScored,
  });

  final List<AnswerReview> answers;
  final bool isScored;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const VoxoraSectionHeader(title: 'Answer by answer'),
        for (final (index, answer) in answers.indexed) ...[
          const SizedBox(height: VoxoraSpacing.sm),
          _AnswerCard(number: index + 1, review: answer, isScored: isScored),
        ],
      ],
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({
    required this.number,
    required this.review,
    required this.isScored,
  });

  final int number;
  final AnswerReview review;
  final bool isScored;

  @override
  Widget build(BuildContext context) {
    final answer = review.answer;
    final score = review.score;
    return VoxoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Question $number${review.isFollowUp ? ' · Follow-up' : ''}',
                  style: VoxoraTypography.labelMedium,
                ),
              ),
              if (answer == null)
                const VoxoraBadge(label: 'Skipped')
              else if (score != null)
                VoxoraBadge(
                  label: VoxoraFormatters.percent(score),
                  tone: VoxoraBadgeTone.forScore(score),
                  mono: true,
                ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.xs),
          Text(review.question, style: VoxoraTypography.titleMedium),
          if (answer != null) _Part(label: 'You said', text: answer),
          if (review.feedback.isNotEmpty)
            _Part(label: 'Feedback', text: review.feedback),
          if (review.missingConcepts.isNotEmpty)
            _Part(
              label: 'What was missing',
              text: review.missingConcepts.join('\n'),
            ),
          if (review.strongerAnswer.isNotEmpty)
            _Part(label: 'A stronger answer', text: review.strongerAnswer),
          if (isScored && answer != null && score == null)
            const _Part(
              label: 'Feedback',
              text: 'No feedback was produced for this answer.',
            ),
        ],
      ),
    );
  }
}

class _Part extends StatelessWidget {
  const _Part({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: VoxoraSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: VoxoraTypography.labelMedium.copyWith(
              color: VoxoraColors.textMuted,
            ),
          ),
          const SizedBox(height: VoxoraSpacing.xxs),
          SelectableText(
            text,
            style: VoxoraTypography.bodyMedium.copyWith(
              color: VoxoraColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
