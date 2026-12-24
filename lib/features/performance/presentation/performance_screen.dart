import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config/app_constants.dart';
import '../../../core/layout/voxora_breakpoints.dart';
import '../../../core/mock/mock_services.dart';
import '../../../core/state/performance_analytics.dart';
import '../../../core/state/session_history_controller.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_empty_state.dart';
import '../../../core/widgets/voxora_notice.dart';
import '../../../core/widgets/voxora_skeleton_box.dart';
import '../../dashboard/presentation/widgets/score_trend_card.dart';
import 'widgets/activity_card.dart';
import 'widgets/feedback_themes_card.dart';
import 'widgets/performance_summary.dart';
import 'widgets/score_breakdown_card.dart';

/// Screen 12 — Performance Analytics.
class PerformanceScreen extends ConsumerWidget {
  const PerformanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analyticsAsync = ref.watch(performanceAnalyticsProvider);

    return ColoredBox(
      color: VoxoraColors.background,
      child: analyticsAsync.when(
        loading: () => const _PerformanceLoadingState(),
        error: (error, _) => VoxoraEmptyState(
          icon: LucideIcons.circleAlert,
          title: 'Could not load performance',
          message: 'Your session scores are unavailable right now.',
          action: VoxoraButton(
            label: 'Retry',
            icon: LucideIcons.refreshCw,
            onPressed: () => ref.invalidate(sessionRecordsProvider),
          ),
        ),
        data: (analytics) => analytics.isEmpty
            ? VoxoraEmptyState(
                icon: LucideIcons.trendingUp,
                title: 'No scores to analyse yet',
                message:
                    'Complete a mock interview to see your average, trend, '
                    'and strongest skills.',
                action: VoxoraButton(
                  label: 'Start an interview',
                  icon: LucideIcons.mic,
                  onPressed: () => context.go(AppRoutes.setup),
                ),
              )
            : _PerformanceContent(analytics: analytics),
      ),
    );
  }
}

class _PerformanceContent extends ConsumerWidget {
  const _PerformanceContent({required this.analytics});

  final PerformanceAnalytics analytics;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDemo = ref.watch(sessionHistoryRepositoryProvider).isDemo;
    final count = analytics.sessions.length;

    final trend = ScoreTrendCard(
      sessions: analytics.sessions,
      latestDelta: analytics.latestDelta,
    );
    final activity = ActivityCard(weeks: analytics.weeklyActivity);
    final dimensions = ScoreBreakdownCard(
      title: 'Evaluation dimensions',
      subtitle: 'Average rubric score, strongest first',
      emptyMessage: 'Rubric scores appear after an evaluated session.',
      rows: [
        for (final dimension in analytics.dimensions)
          ScoreBreakdownRow(
            label: dimension.label,
            score: dimension.average,
            sessionCount: dimension.sessionCount,
          ),
      ],
    );
    final modes = ScoreBreakdownCard(
      title: 'Interview types',
      subtitle: 'Average overall score by format',
      emptyMessage: 'Scores by format appear after your first session.',
      rows: [
        for (final mode in analytics.modes)
          ScoreBreakdownRow(
            label: mode.mode.title,
            score: mode.average,
            sessionCount: mode.sessionCount,
          ),
      ],
    );
    final strengths = FeedbackThemesCard(
      title: 'Strengths',
      icon: LucideIcons.circleCheck,
      color: VoxoraColors.success,
      dimensions: analytics.strongest,
      notes: analytics.strengthNotes,
    );
    final focusAreas = FeedbackThemesCard(
      title: 'Focus areas',
      icon: LucideIcons.target,
      color: VoxoraColors.warning,
      dimensions: analytics.weakest,
      notes: analytics.improvementNotes,
    );

    return RefreshIndicator(
      color: VoxoraColors.primary,
      backgroundColor: VoxoraColors.card,
      onRefresh: () async {
        ref.invalidate(sessionRecordsProvider);
        await ref.read(sessionRecordsProvider.future);
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final expanded = constraints.maxWidth >= VoxoraBreakpoints.expanded;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: VoxoraBreakpoints.pageInsets(constraints.maxWidth),
            children: [
              const Text(
                'Your progress',
                style: VoxoraTypography.headlineMedium,
              ),
              const SizedBox(height: VoxoraSpacing.xxs),
              Text(
                'Based on $count scored ${count == 1 ? 'session' : 'sessions'}',
                style: VoxoraTypography.bodyMedium,
              ),
              const SizedBox(height: VoxoraSpacing.lg),
              if (isDemo) ...[
                const VoxoraNotice(
                  message:
                      'Calculated from sample sessions, not your own '
                      'interviews.',
                ),
                const SizedBox(height: VoxoraSpacing.md),
              ],
              PerformanceSummary(analytics: analytics),
              const SizedBox(height: VoxoraSpacing.md),
              if (expanded) ...[
                _CardPair(left: trend, right: activity),
                const SizedBox(height: VoxoraSpacing.md),
                _CardPair(left: dimensions, right: modes),
                const SizedBox(height: VoxoraSpacing.md),
                _CardPair(left: strengths, right: focusAreas),
              ] else
                for (final card in [
                  trend,
                  dimensions,
                  strengths,
                  focusAreas,
                  modes,
                  activity,
                ]) ...[card, const SizedBox(height: VoxoraSpacing.md)],
            ],
          );
        },
      ),
    );
  }
}

class _CardPair extends StatelessWidget {
  const _CardPair({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: VoxoraSpacing.md),
        Expanded(child: right),
      ],
    );
  }
}

class _PerformanceLoadingState extends StatelessWidget {
  const _PerformanceLoadingState();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: VoxoraBreakpoints.pageInsets(constraints.maxWidth),
        children: const [
          VoxoraSkeletonBox(height: 28, widthFactor: 0.5),
          SizedBox(height: VoxoraSpacing.lg),
          VoxoraSkeletonBox(height: 68),
          SizedBox(height: VoxoraSpacing.xs),
          VoxoraSkeletonBox(height: 68),
          SizedBox(height: VoxoraSpacing.md),
          VoxoraSkeletonBox(height: 220),
          SizedBox(height: VoxoraSpacing.md),
          VoxoraSkeletonBox(height: 180),
        ],
      ),
    );
  }
}
