import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config/app_constants.dart';
import '../../../core/mock/mock_services.dart';
import '../../../core/services/interview_models.dart';
import '../../../core/state/performance_analytics.dart';
import '../../../core/state/session_history_controller.dart';
import '../../../core/state/user_profile_controller.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/voxora_badge.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_card.dart';
import '../../../core/widgets/voxora_empty_state.dart';
import '../../../core/widgets/voxora_notice.dart';
import '../../../core/widgets/voxora_section_header.dart';
import '../../../core/widgets/voxora_skeleton_box.dart';
import '../../../core/widgets/voxora_telemetry_tile.dart';
import 'widgets/score_trend_card.dart';
import '../../../core/layout/voxora_breakpoints.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/dots/dot_glyph.dart';
import '../../../core/widgets/dots/dot_meters.dart';
import '../../../core/widgets/dots/dot_wave.dart';
import '../../../core/widgets/voxora_motion.dart';

/// Screen 08 — Main Dashboard (Overview).
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(dashboardOverviewProvider);
    final analyticsAsync = ref.watch(performanceAnalyticsProvider);

    return ColoredBox(
      color: Colors.transparent,
      child: overviewAsync.when(
        loading: () => const _DashboardLoadingState(),
        error: (error, _) => _DashboardErrorState(
          onRetry: () => ref.invalidate(dashboardOverviewProvider),
        ),
        data: (snapshot) => analyticsAsync.when(
          loading: () => const _DashboardLoadingState(),
          error: (error, _) => _DashboardErrorState(
            onRetry: () => ref.invalidate(sessionRecordsProvider),
          ),
          data: (analytics) => RefreshIndicator(
            color: VoxoraColors.primary,
            backgroundColor: VoxoraColors.card,
            onRefresh: () async {
              ref.invalidate(dashboardOverviewProvider);
              ref.invalidate(sessionRecordsProvider);
              await Future.wait([
                ref.read(dashboardOverviewProvider.future),
                ref.read(sessionRecordsProvider.future),
              ]);
            },
            child: _DashboardContent(snapshot: snapshot, analytics: analytics),
          ),
        ),
      ),
    );
  }
}

class _DashboardErrorState extends StatelessWidget {
  const _DashboardErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return VoxoraEmptyState(
      icon: LucideIcons.circleAlert,
      title: 'Could not load overview',
      message: 'Check your connection or try refreshing your dashboard data.',
      action: VoxoraButton(
        label: 'Retry',
        icon: LucideIcons.refreshCw,
        onPressed: onRetry,
      ),
    );
  }
}

class _DashboardContent extends ConsumerWidget {
  const _DashboardContent({required this.snapshot, required this.analytics});

  final DashboardSnapshot snapshot;
  final PerformanceAnalytics analytics;

  static const int _recentSessionCount = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unfinished = ref
        .watch(sessionHistoryProvider)
        .where((session) => session.stage == SessionStage.inProgress)
        .firstOrNull;
    final profileFirstName = ref.watch(userProfileProvider).value?.firstName;
    final showsSampleSessions =
        !analytics.isEmpty &&
        ref.watch(sessionHistoryRepositoryProvider).isDemo;

    final resumeInterview = unfinished == null
        ? null
        : _UnfinishedCard(session: unfinished);
    final notice = showsSampleSessions
        ? const VoxoraNotice(
            message:
                'Scores and sessions below are sample data, not your own '
                'interviews.',
          )
        : null;
    final greeting = _GreetingSection(firstName: profileFirstName ?? '');
    final stats = _StatsRow(analytics: analytics);
    final trend = ScoreTrendCard(
      title: 'Readiness trend',
      sessions: analytics.sessions,
      latestDelta: analytics.latestDelta,
    );
    final resume = _ResumeStatusCard(resume: snapshot.resume);
    final recent = _RecentSessionsSection(
      sessions: analytics.sessions.reversed
          .take(_recentSessionCount)
          .toList(growable: false),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < VoxoraBreakpoints.expanded) {
          return ListView(
            padding: VoxoraBreakpoints.pageInsets(
              constraints.maxWidth,
              maxContentWidth: 640,
            ),
            children: _spaced([
              Reveal(child: greeting),
              ?resumeInterview,
              ?notice,
              Reveal(order: 1, child: stats),
              const Reveal(order: 2, child: _QuickOptionsSection()),
              trend,
              resume,
              recent,
            ]),
          );
        }
        return ListView(
          padding: VoxoraBreakpoints.pageInsets(
            constraints.maxWidth,
            maxContentWidth: 1240,
          ).copyWith(top: VoxoraSpacing.xl),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 7,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _spaced([
                      Reveal(child: greeting),
                      ?notice,
                      Reveal(order: 1, child: stats),
                      trend,
                    ]),
                  ),
                ),
                const SizedBox(width: VoxoraSpacing.xl),
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _spaced([
                      ?resumeInterview,
                      const Reveal(order: 2, child: _QuickOptionsSection()),
                      resume,
                      recent,
                    ]),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  static List<Widget> _spaced(List<Widget> sections) => [
    for (final section in sections) ...[
      section,
      const SizedBox(height: VoxoraSpacing.xl),
    ],
  ];
}

class _UnfinishedCard extends StatelessWidget {
  const _UnfinishedCard({required this.session});

  final InterviewSessionRecord session;

  @override
  Widget build(BuildContext context) => VoxoraCard(
    borderColor: VoxoraColors.primary,
    onTap: () => context.go(AppRoutes.resumeInterview(session.id)),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: VoxoraSectionHeader(
                title: 'Continue your interview',
                subtitle:
                    '${session.topic} · '
                    '${session.questionsAnswered} of '
                    '${session.totalQuestions} answered',
              ),
            ),
            const Icon(LucideIcons.play, size: 20, color: VoxoraColors.primary),
          ],
        ),
        const SizedBox(height: VoxoraSpacing.md),
        DotMeter(
          value: session.totalQuestions == 0
              ? 0
              : session.questionsAnswered / session.totalQuestions,
          segments: session.totalQuestions,
        ),
      ],
    ),
  );
}

/// Poster-like opening panel: who you are, the voice line, and one action.
class _GreetingSection extends StatelessWidget {
  const _GreetingSection({required this.firstName});

  /// Empty until the user saves a name in their profile.
  final String firstName;

  @override
  Widget build(BuildContext context) {
    final now = voxoraClock();
    final greeting = switch (now.hour) {
      < 12 => 'Good morning',
      < 17 => 'Good afternoon',
      _ => 'Good evening',
    };
    return CornerMarks(
      child: Container(
        decoration: BoxDecoration(
          color: VoxoraColors.surface,
          border: Border.all(color: VoxoraColors.border),
        ),
        padding: const EdgeInsets.all(VoxoraSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              VoxoraFormatters.shortDate(now).toUpperCase(),
              style: VoxoraTypography.eyebrow,
            ),
            const SizedBox(height: VoxoraSpacing.sm),
            Text(
              firstName.isEmpty ? '$greeting.' : '$greeting, $firstName.',
              style: VoxoraTypography.displaySmall,
            ),
            const SizedBox(height: VoxoraSpacing.xs),
            Text(
              'Ready to sharpen your interview skills?',
              style: VoxoraTypography.bodyMedium.copyWith(fontSize: 15),
            ),
            const SizedBox(height: VoxoraSpacing.md),
            const DotWaveReveal(height: 104),
            const SizedBox(height: VoxoraSpacing.lg),
            VoxoraButton(
              label: 'Start mock viva',
              icon: LucideIcons.mic,
              expand: true,
              onPressed: () =>
                  context.go(AppRoutes.setupWithMode(InterviewMode.viva.name)),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.analytics});

  final PerformanceAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    final average = analytics.averageScore;

    return VoxoraStatStrip(
      tiles: [
        VoxoraTelemetryTile(
          label: 'Readiness',
          value: average == null ? '–' : VoxoraFormatters.percent(average),
          highlight: true,
        ),
        VoxoraTelemetryTile(
          label: 'Interviews',
          value: '${analytics.sessions.length}',
        ),
        VoxoraTelemetryTile(
          label: 'Practice',
          value: analytics.isEmpty
              ? '–'
              : VoxoraFormatters.durationLabel(analytics.totalPractice),
        ),
      ],
    );
  }
}

class _QuickOptionsSection extends StatelessWidget {
  const _QuickOptionsSection();

  static const List<(InterviewMode, String)> _options = [
    (InterviewMode.viva, 'Core CS & subject viva'),
    (InterviewMode.technical, 'DSA, systems & code'),
    (InterviewMode.placement, 'Role-specific & HR'),
    (InterviewMode.projectDefence, 'Defend your codebase'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const VoxoraSectionHeader(
          title: 'Quick start',
          subtitle: 'Choose a simulation format',
        ),
        const SizedBox(height: VoxoraSpacing.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _QuickOptionCard(
                  index: 0,
                  mode: _options[0].$1,
                  subtitle: _options[0].$2,
                ),
              ),
              const SizedBox(width: VoxoraSpacing.xs),
              Expanded(
                child: _QuickOptionCard(
                  index: 1,
                  mode: _options[1].$1,
                  subtitle: _options[1].$2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: VoxoraSpacing.xs),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _QuickOptionCard(
                  index: 2,
                  mode: _options[2].$1,
                  subtitle: _options[2].$2,
                ),
              ),
              const SizedBox(width: VoxoraSpacing.xs),
              Expanded(
                child: _QuickOptionCard(
                  index: 3,
                  mode: _options[3].$1,
                  subtitle: _options[3].$2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickOptionCard extends StatelessWidget {
  const _QuickOptionCard({
    required this.index,
    required this.mode,
    required this.subtitle,
  });

  final int index;
  final InterviewMode mode;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    // The first format is the usual starting point, so it carries the color.
    final isFeatured = index == 0;
    final ink = isFeatured ? VoxoraColors.onPrimary : VoxoraColors.textPrimary;
    return VoxoraCard(
      fill: isFeatured ? VoxoraColors.primary : null,
      borderColor: isFeatured ? VoxoraColors.primary : null,
      onTap: () => context.go(AppRoutes.setupWithMode(mode.name)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DotGlyph(
                DotGlyphShape.forMode(mode),
                pitch: 5.5,
                color: ink,
                accent: isFeatured
                    ? VoxoraColors.textPrimary
                    : VoxoraColors.primary,
                unlit: isFeatured ? VoxoraColors.primaryDeep : null,
              ),
              const Spacer(),
              Icon(
                LucideIcons.arrowUpRight,
                size: 16,
                color: isFeatured ? ink : VoxoraColors.textMuted,
              ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.xl),
          Text(
            mode.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: VoxoraTypography.titleMedium.copyWith(color: ink),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: VoxoraTypography.bodySmall.copyWith(
              color: isFeatured ? ink : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResumeStatusCard extends StatelessWidget {
  const _ResumeStatusCard({required this.resume});

  final ResumeProfile? resume;

  @override
  Widget build(BuildContext context) {
    final profile = resume;
    if (profile == null) {
      return VoxoraCard(
        level: VoxoraSurfaceLevel.surface,
        onTap: () => context.push(AppRoutes.resume),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: VoxoraColors.card,
                borderRadius: VoxoraSpacing.borderRadiusSm,
                border: Border.all(
                  color: VoxoraColors.border,
                  width: VoxoraSpacing.borderWidth,
                ),
              ),
              child: const Icon(
                LucideIcons.upload,
                size: 18,
                color: VoxoraColors.textSecondary,
              ),
            ),
            const SizedBox(width: VoxoraSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No resume uploaded',
                    style: VoxoraTypography.titleMedium.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Upload a PDF to tailor interview questions.',
                    style: VoxoraTypography.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: VoxoraColors.textMuted,
            ),
          ],
        ),
      );
    }

    final badgeTone = switch (profile.status) {
      ResumeStatus.ready => VoxoraBadgeTone.success,
      ResumeStatus.processing => VoxoraBadgeTone.accent,
      ResumeStatus.needsReview => VoxoraBadgeTone.warning,
      ResumeStatus.notUploaded => VoxoraBadgeTone.neutral,
    };

    return VoxoraCard(
      onTap: () => context.push(AppRoutes.resume),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: VoxoraColors.surface,
                  borderRadius: VoxoraSpacing.borderRadiusSm,
                  border: Border.all(
                    color: VoxoraColors.border,
                    width: VoxoraSpacing.borderWidth,
                  ),
                ),
                child: const Icon(
                  LucideIcons.fileText,
                  size: 18,
                  color: VoxoraColors.textSecondary,
                ),
              ),
              const SizedBox(width: VoxoraSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.isSample
                          ? 'Sample resume, not yours'
                          : 'Resume status',
                      style: VoxoraTypography.labelSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VoxoraTypography.titleMedium.copyWith(
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: VoxoraSpacing.xs),
              VoxoraBadge(
                label: profile.isSample ? 'Sample' : profile.status.label,
                tone: profile.isSample ? VoxoraBadgeTone.neutral : badgeTone,
              ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.sm),
          const Divider(height: 1),
          const SizedBox(height: VoxoraSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${VoxoraFormatters.fileSizeKb(profile.fileSizeKb)} · '
                  '${profile.skillsDetected} skills · '
                  '${profile.projectsDetected} projects',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: VoxoraTypography.monoSmall,
                ),
              ),
              const SizedBox(width: VoxoraSpacing.xs),
              Text(
                'Manage',
                style: VoxoraTypography.labelMedium.copyWith(
                  color: VoxoraColors.primary,
                ),
              ),
              const SizedBox(width: 2),
              const Icon(
                LucideIcons.chevronRight,
                size: 14,
                color: VoxoraColors.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentSessionsSection extends StatelessWidget {
  const _RecentSessionsSection({required this.sessions});

  final List<InterviewSessionRecord> sessions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        VoxoraSectionHeader(
          title: 'Recent sessions',
          subtitle: sessions.isEmpty
              ? 'No completed interviews yet'
              : 'Tap a session to inspect feedback',
          trailing: sessions.isEmpty
              ? null
              : TextButton(
                  onPressed: () => context.go(AppRoutes.history),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: VoxoraSpacing.xs,
                    ),
                  ),
                  child: Text(
                    'View all',
                    style: VoxoraTypography.labelMedium.copyWith(
                      color: VoxoraColors.primary,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: VoxoraSpacing.sm),
        if (sessions.isEmpty)
          VoxoraCard(
            level: VoxoraSurfaceLevel.surface,
            padding: const EdgeInsets.all(VoxoraSpacing.md),
            child: VoxoraEmptyState(
              icon: LucideIcons.micOff,
              title: 'No sessions recorded',
              message: 'Run your first mock viva to unlock readiness scores and turn-by-turn feedback.',
              action: VoxoraButton(
                label: 'Start first session',
                icon: LucideIcons.play,
                variant: VoxoraButtonVariant.secondary,
                onPressed: () => context.go(AppRoutes.setup),
              ),
            ),
          )
        else
          for (var i = 0; i < sessions.length; i++) ...[
            _RecentSessionCard(session: sessions[i]),
            if (i < sessions.length - 1)
              const SizedBox(height: VoxoraSpacing.xs),
          ],
      ],
    );
  }
}

class _RecentSessionCard extends StatelessWidget {
  const _RecentSessionCard({required this.session});

  final InterviewSessionRecord session;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      padding: const EdgeInsets.all(VoxoraSpacing.sm),
      onTap: () => context.push(AppRoutes.feedbackFor(session.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.topic,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: VoxoraTypography.titleMedium.copyWith(fontSize: 14),
                ),
                const SizedBox(height: VoxoraSpacing.xxs),
                Wrap(
                  spacing: VoxoraSpacing.xs,
                  runSpacing: VoxoraSpacing.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    VoxoraBadge(label: session.mode.label),
                    Text(
                      '${session.id} · ${VoxoraFormatters.durationLabel(session.duration)}',
                      style: VoxoraTypography.monoSmall,
                    ),
                  ],
                ),
                const SizedBox(height: VoxoraSpacing.xxs),
                Text(
                  VoxoraFormatters.shortDateTime(session.completedAt),
                  style: VoxoraTypography.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: VoxoraSpacing.sm),
          Text(
            VoxoraFormatters.score(session.overallScore),
            style: VoxoraTypography.monoDisplay.copyWith(fontSize: 26),
          ),
          const SizedBox(width: VoxoraSpacing.xxs),
          const Icon(
            LucideIcons.chevronRight,
            size: 16,
            color: VoxoraColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _DashboardLoadingState extends StatelessWidget {
  const _DashboardLoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: VoxoraSpacing.screenInsets,
      children: const [
        VoxoraSkeletonBox(height: 320),
        SizedBox(height: VoxoraSpacing.xl),
        Row(
          children: [
            Expanded(child: VoxoraSkeletonBox(height: 78)),
            SizedBox(width: VoxoraSpacing.xs),
            Expanded(child: VoxoraSkeletonBox(height: 78)),
            SizedBox(width: VoxoraSpacing.xs),
            Expanded(child: VoxoraSkeletonBox(height: 78)),
          ],
        ),
        SizedBox(height: VoxoraSpacing.xl),
        VoxoraSkeletonBox(height: 18, widthFactor: 0.35),
        SizedBox(height: VoxoraSpacing.sm),
        Row(
          children: [
            Expanded(child: VoxoraSkeletonBox(height: 148)),
            SizedBox(width: VoxoraSpacing.xs),
            Expanded(child: VoxoraSkeletonBox(height: 148)),
          ],
        ),
        SizedBox(height: VoxoraSpacing.xs),
        Row(
          children: [
            Expanded(child: VoxoraSkeletonBox(height: 148)),
            SizedBox(width: VoxoraSpacing.xs),
            Expanded(child: VoxoraSkeletonBox(height: 148)),
          ],
        ),
        SizedBox(height: VoxoraSpacing.xl),
        VoxoraSkeletonBox(height: 196),
      ],
    );
  }
}
