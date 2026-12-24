import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/layout/voxora_breakpoints.dart';
import '../../../../core/state/performance_analytics.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/voxora_telemetry_tile.dart';

/// Headline metric tiles: two per row on phones, four when wide.
class PerformanceSummary extends StatelessWidget {
  const PerformanceSummary({super.key, required this.analytics});

  final PerformanceAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    final average = analytics.averageScore;
    final best = analytics.bestScore;
    final tiles = [
      VoxoraTelemetryTile(
        label: 'Average score',
        value: average == null ? '–' : VoxoraFormatters.percent(average),
        icon: LucideIcons.gauge,
        highlight: true,
      ),
      VoxoraTelemetryTile(
        label: 'Best score',
        value: best == null ? '–' : VoxoraFormatters.percent(best),
        icon: LucideIcons.trophy,
      ),
      VoxoraTelemetryTile(
        label: 'Completed',
        value: '${analytics.completedCount} of ${analytics.sessions.length}',
        icon: LucideIcons.circleCheck,
      ),
      VoxoraTelemetryTile(
        label: 'Practice time',
        value: VoxoraFormatters.durationLabel(analytics.totalPractice),
        icon: LucideIcons.clock,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final perRow = constraints.maxWidth >= VoxoraBreakpoints.medium ? 4 : 2;
        return Column(
          children: [
            for (var start = 0; start < tiles.length; start += perRow) ...[
              if (start > 0) const SizedBox(height: VoxoraSpacing.xs),
              Row(
                children: [
                  for (var i = start; i < start + perRow; i++) ...[
                    if (i > start) const SizedBox(width: VoxoraSpacing.xs),
                    Expanded(child: tiles[i]),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
