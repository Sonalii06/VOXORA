import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/config/app_constants.dart';
import '../../../../core/state/performance_analytics.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/voxora_card.dart';

/// Strongest or weakest dimensions plus recent evaluator notes.
class FeedbackThemesCard extends StatelessWidget {
  const FeedbackThemesCard({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.dimensions,
    required this.notes,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<DimensionScore> dimensions;
  final List<SessionNote> notes;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      padding: const EdgeInsets.symmetric(vertical: VoxoraSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: VoxoraSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 16, color: color),
                    const SizedBox(width: VoxoraSpacing.xs),
                    Expanded(
                      child: Text(title, style: VoxoraTypography.titleMedium),
                    ),
                  ],
                ),
                const SizedBox(height: VoxoraSpacing.xs),
                Text(
                  dimensions.isEmpty
                      ? 'Not enough rubric scores to compare yet.'
                      : [
                          for (final dimension in dimensions)
                            '${dimension.label} '
                                '${VoxoraFormatters.percent(dimension.average)}',
                        ].join(' · '),
                  style: VoxoraTypography.bodyMedium.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          if (notes.isNotEmpty) const SizedBox(height: VoxoraSpacing.xs),
          for (final note in notes) _NoteTile(note: note),
        ],
      ),
    );
  }
}

class _NoteTile extends StatelessWidget {
  const _NoteTile({required this.note});

  final SessionNote note;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push(AppRoutes.feedbackFor(note.session.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: VoxoraSpacing.md,
          vertical: VoxoraSpacing.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note.text,
                    style: VoxoraTypography.bodyMedium.copyWith(
                      fontSize: 13,
                      color: VoxoraColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    note.session.topic,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VoxoraTypography.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: VoxoraSpacing.xs),
            const Icon(
              LucideIcons.chevronRight,
              size: 14,
              color: VoxoraColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
