import 'package:material_ui/material_ui.dart';

import '../../../../core/services/interview_models.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/voxora_card.dart';
import '../../../../core/widgets/voxora_section_header.dart';
import '../../../../core/widgets/dots/dot_meters.dart';

/// Recorded rubric scores with the evaluator's reasoning.
class RubricSection extends StatelessWidget {
  const RubricSection({super.key, required this.rubric});

  final List<RubricCriterion> rubric;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Evaluation',
      emptyMessage: 'No rubric scores were recorded.',
      children: [
        for (final criterion in rubric)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(criterion.label, style: VoxoraTypography.titleMedium),
                    const SizedBox(height: VoxoraSpacing.xs),
                    DotMeter(value: criterion.score / 100),
                    const SizedBox(height: VoxoraSpacing.xs),
                    if (criterion.summary.isNotEmpty)
                      Text(
                        criterion.summary,
                        style: VoxoraTypography.bodyMedium.copyWith(
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: VoxoraSpacing.sm),
              Text(
                VoxoraFormatters.percent(criterion.score),
                style: VoxoraTypography.monoDisplay.copyWith(fontSize: 24),
              ),
            ],
          ),
      ],
    );
  }
}

/// Recorded strengths or focus areas.
class FeedbackNotesSection extends StatelessWidget {
  const FeedbackNotesSection({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.notes,
    required this.emptyMessage,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> notes;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: title,
      emptyMessage: emptyMessage,
      children: [
        for (final note in notes)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, size: 16, color: color),
              ),
              const SizedBox(width: VoxoraSpacing.sm),
              Expanded(child: Text(note, style: VoxoraTypography.bodyMedium)),
            ],
          ),
      ],
    );
  }
}

/// Recorded question and answer turns with any evaluator notes.
class TranscriptSection extends StatelessWidget {
  const TranscriptSection({super.key, required this.transcript});

  final List<TranscriptTurn> transcript;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Transcript',
      emptyMessage: 'No transcript was recorded.',
      children: [
        for (final turn in transcript)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      turn.speaker.label,
                      style: VoxoraTypography.labelMedium.copyWith(
                        color: turn.speaker == TranscriptSpeaker.interviewer
                            ? VoxoraColors.primary
                            : VoxoraColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    VoxoraFormatters.timer(turn.timestamp),
                    style: VoxoraTypography.monoSmall,
                  ),
                ],
              ),
              const SizedBox(height: VoxoraSpacing.xxs),
              Text(turn.text, style: VoxoraTypography.bodyMedium),
              if (turn.note case final note? when note.isNotEmpty) ...[
                const SizedBox(height: VoxoraSpacing.xxs),
                Text('Note: $note', style: VoxoraTypography.bodySmall),
              ],
            ],
          ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.emptyMessage,
    required this.children,
  });

  final String title;
  final String emptyMessage;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VoxoraSectionHeader(title: title),
          if (children.isEmpty) ...[
            const SizedBox(height: VoxoraSpacing.sm),
            Text(emptyMessage, style: VoxoraTypography.bodyMedium),
          ],
          for (final child in children) ...[
            const SizedBox(height: VoxoraSpacing.md),
            child,
          ],
        ],
      ),
    );
  }
}
