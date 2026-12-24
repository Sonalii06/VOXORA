import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/voxora_card.dart';
import '../../../../core/widgets/voxora_section_header.dart';

/// One labelled average inside a [ScoreBreakdownCard].
class ScoreBreakdownRow {
  const ScoreBreakdownRow({
    required this.label,
    required this.score,
    required this.sessionCount,
  });

  final String label;
  final double score;
  final int sessionCount;
}

/// Horizontal bars comparing average scores on a shared 0–100 scale.
class ScoreBreakdownCard extends StatelessWidget {
  const ScoreBreakdownCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.emptyMessage,
    required this.rows,
  });

  final String title;
  final String subtitle;
  final String emptyMessage;
  final List<ScoreBreakdownRow> rows;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VoxoraSectionHeader(title: title, subtitle: subtitle),
          if (rows.isEmpty) ...[
            const SizedBox(height: VoxoraSpacing.md),
            Text(emptyMessage, style: VoxoraTypography.bodySmall),
          ],
          for (final row in rows) ...[
            const SizedBox(height: VoxoraSpacing.md),
            _ScoreBar(row: row),
          ],
        ],
      ),
    );
  }
}

class _ScoreBar extends StatelessWidget {
  const _ScoreBar({required this.row});

  final ScoreBreakdownRow row;

  @override
  Widget build(BuildContext context) {
    final sessions = row.sessionCount == 1 ? 'session' : 'sessions';

    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: VoxoraTypography.bodyMedium.copyWith(
                    fontSize: 13,
                    color: VoxoraColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: VoxoraSpacing.xs),
              Text(
                '${row.sessionCount} $sessions',
                style: VoxoraTypography.bodySmall,
              ),
              const SizedBox(width: VoxoraSpacing.sm),
              Text(
                VoxoraFormatters.percent(row.score),
                style: VoxoraTypography.monoMedium,
              ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.xs),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: (row.score / 100).clamp(0.0, 1.0),
              minHeight: 4,
              color: VoxoraColors.primary,
              backgroundColor: VoxoraColors.border,
              borderRadius: VoxoraSpacing.borderRadiusPill,
            ),
          ),
        ],
      ),
    );
  }
}
