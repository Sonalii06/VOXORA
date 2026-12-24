import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/services/interview_models.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/voxora_badge.dart';
import '../../../../core/widgets/voxora_card.dart';
import '../../../../core/widgets/voxora_section_header.dart';
import 'readiness_trend_chart.dart';

/// Overall score per session, showing as many recent sessions as fit.
class ScoreTrendCard extends StatelessWidget {
  const ScoreTrendCard({
    super.key,
    this.title = 'Score trend',
    required this.sessions,
    this.latestDelta,
  });

  final String title;

  /// Evaluated sessions ordered from oldest to newest.
  final List<InterviewSessionRecord> sessions;

  /// Latest score compared with the average of earlier sessions, in points.
  final double? latestDelta;

  /// Horizontal room needed to keep date labels from colliding.
  static const double _minPointSpacing = 52;
  static const int _maxPoints = 12;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final capacity = (constraints.maxWidth / _minPointSpacing)
              .floor()
              .clamp(2, _maxPoints);
          final hiddenCount = sessions.length > capacity
              ? sessions.length - capacity
              : 0;
          final shown = sessions.sublist(hiddenCount);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              VoxoraSectionHeader(
                title: title,
                subtitle: _subtitle,
                trailing: _deltaBadge,
              ),
              const SizedBox(height: VoxoraSpacing.md),
              Semantics(
                label: [
                  for (final session in shown)
                    '${VoxoraFormatters.monthDay(session.completedAt)}: '
                        '${session.overallScore}%',
                ].join(', '),
                child: ReadinessTrendChart(
                  fullScale: shown.any((session) => session.overallScore! < 60),
                  points: [
                    for (final session in shown)
                      ReadinessTrendPoint(
                        label: VoxoraFormatters.monthDay(session.completedAt),
                        score: session.overallScore!,
                        sessionId: session.id,
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  int? get _roundedDelta => latestDelta?.round();

  String get _subtitle {
    final delta = _roundedDelta;
    if (delta == null) return 'Overall score by session';
    if (delta == 0) return 'Latest matches your earlier average';
    return delta > 0
        ? 'Latest is above your earlier average'
        : 'Latest is below your earlier average';
  }

  Widget? get _deltaBadge {
    final delta = _roundedDelta;
    if (delta == null || delta == 0) return null;
    return VoxoraBadge(
      label: '${delta > 0 ? '+' : ''}$delta ${delta.abs() == 1 ? 'pt' : 'pts'}',
      icon: delta > 0 ? LucideIcons.trendingUp : LucideIcons.trendingDown,
      tone: delta > 0 ? VoxoraBadgeTone.success : VoxoraBadgeTone.warning,
      mono: true,
    );
  }
}
