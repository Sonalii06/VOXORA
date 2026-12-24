import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/state/performance_analytics.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/voxora_card.dart';
import '../../../../core/widgets/voxora_section_header.dart';

/// Sessions finished per week, including weeks without practice.
class ActivityCard extends StatelessWidget {
  const ActivityCard({super.key, required this.weeks});

  final List<WeeklyActivity> weeks;

  static const double _maxBarHeight = 96;

  @override
  Widget build(BuildContext context) {
    final peak = weeks.fold(
      0,
      (highest, week) =>
          week.sessionCount > highest ? week.sessionCount : highest,
    );

    return VoxoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VoxoraSectionHeader(
            title: 'Interview activity',
            subtitle: peak == 0
                ? 'No sessions in the last ${weeks.length} weeks'
                : 'Sessions per week, by week starting',
          ),
          const SizedBox(height: VoxoraSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final week in weeks)
                Expanded(
                  child: _WeekBar(
                    week: week,
                    barHeight: peak == 0
                        ? 0
                        : _maxBarHeight * week.sessionCount / peak,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeekBar extends StatelessWidget {
  const _WeekBar({required this.week, required this.barHeight});

  final WeeklyActivity week;
  final double barHeight;

  @override
  Widget build(BuildContext context) {
    final label = VoxoraFormatters.monthDay(week.weekStart);

    return Semantics(
      label: 'Week of $label: ${week.sessionCount} sessions',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${week.sessionCount}',
            style: VoxoraTypography.monoSmall.copyWith(
              color: week.sessionCount == 0
                  ? VoxoraColors.textMuted
                  : VoxoraColors.textPrimary,
            ),
          ),
          const SizedBox(height: VoxoraSpacing.xxs),
          // One block per session; quiet weeks keep a single unlit block.
          SizedBox(
            height: barHeight < 6 ? 6 : barHeight,
            width: 26,
            child: Column(
              children: [
                for (var i = 0; i < math.max(1, week.sessionCount); i++) ...[
                  if (i > 0) const SizedBox(height: 3),
                  Expanded(
                    child: ColoredBox(
                      color: week.sessionCount == 0
                          ? VoxoraColors.dotOff
                          : VoxoraColors.primary,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: VoxoraSpacing.xs),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: VoxoraTypography.monoSmall.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }
}
