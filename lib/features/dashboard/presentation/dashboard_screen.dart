import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config/app_constants.dart';
import '../../../core/mock/mock_services.dart';
import '../../../core/services/interview_models.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/voxora_badge.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_card.dart';
import '../../../core/widgets/voxora_empty_state.dart';
import '../../../core/widgets/voxora_section_header.dart';
import '../../../core/widgets/voxora_telemetry_tile.dart';
import 'widgets/readiness_trend_chart.dart';

/// Screen 08 — Main Dashboard (Overview).
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(dashboardOverviewProvider);

    return ColoredBox(
      color: VoxoraColors.background,
      child: overviewAsync.when(
        loading: () => const _DashboardLoadingState(),
        error: (error, _) => VoxoraEmptyState(
          icon: LucideIcons.circleAlert,
          title: 'Could not load overview',
          message: 'Check your connection or try refreshing your dashboard data.',
          action: VoxoraButton(
            label: 'Retry',
            icon: LucideIcons.refreshCw,
            onPressed: () => ref.invalidate(dashboardOverviewProvider),
          ),
        ),
        data: (snapshot) => RefreshIndicator(
          color: VoxoraColors.primary,
          backgroundColor: VoxoraColors.card,
          onRefresh: () async {
            ref.invalidate(dashboardOverviewProvider);
            await ref.read(dashboardOverviewProvider.future);
          },
          child: _DashboardContent(snapshot: snapshot),
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: VoxoraSpacing.screenInsets,
      children: [
        _GreetingSection(firstName: snapshot.candidateFirstName),
        const SizedBox(height: VoxoraSpacing.xl),
        _StatsRow(snapshot: snapshot),
        const SizedBox(height: VoxoraSpacing.xl),
        const _QuickOptionsSection(),
        const SizedBox(height: VoxoraSpacing.xl),
        _TrendSection(snapshot: snapshot),
        const SizedBox(height: VoxoraSpacing.xl),
        _ResumeStatusCard(resume: snapshot.resume),
        const SizedBox(height: VoxoraSpacing.xl),
        _RecentSessionsSection(sessions: snapshot.recentSessions),
        const SizedBox(height: VoxoraSpacing.md),
      ],
    );
  }
}

class _GreetingSection extends StatelessWidget {
  const _GreetingSection({required this.firstName});

  final String firstName;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Good morning, $firstName.',
          style: VoxoraTypography.displaySmall,
        ),
        const SizedBox(height: VoxoraSpacing.xs),
        Text(
          'Ready to sharpen your interview skills?',
          style: VoxoraTypography.bodyMedium.copyWith(fontSize: 15),
        ),
        const SizedBox(height: VoxoraSpacing.md),
        VoxoraButton(
          label: 'Start mock viva',
          icon: LucideIcons.mic,
          expand: true,
          onPressed: () => context.go(
            AppRoutes.setupWithMode(InterviewMode.viva.name),
          ),
        ),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: VoxoraTelemetryTile(
            label: 'Interviews',
            value: '${snapshot.totalInterviews}',
            icon: LucideIcons.messageSquare,
          ),
        ),
        const SizedBox(width: VoxoraSpacing.xs),
        Expanded(
          child: VoxoraTelemetryTile(
            label: 'Avg readiness',
            value: VoxoraFormatters.percent(snapshot.averageReadiness),
            icon: LucideIcons.gauge,
            highlight: true,
          ),
        ),
        const SizedBox(width: VoxoraSpacing.xs),
        Expanded(
          child: VoxoraTelemetryTile(
            label: 'Practice',
            value: VoxoraFormatters.durationLabel(
              snapshot.totalPracticeDuration,
            ),
            icon: LucideIcons.clock,
          ),
        ),
      ],
    );
  }
}

class _QuickOptionsSection extends StatelessWidget {
  const _QuickOptionsSection();

  static const List<_QuickOption> _options = [
    _QuickOption(
      mode: InterviewMode.viva,
      subtitle: 'Core CS & subject viva',
      icon: LucideIcons.graduationCap,
    ),
    _QuickOption(
      mode: InterviewMode.technical,
      subtitle: 'DSA, systems & code',
      icon: LucideIcons.code,
    ),
    _QuickOption(
      mode: InterviewMode.placement,
      subtitle: 'Role-specific & HR',
      icon: LucideIcons.briefcase,
    ),
    _QuickOption(
      mode: InterviewMode.projectDefence,
      subtitle: 'Defend your codebase',
      icon: LucideIcons.gitBranch,
    ),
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
              Expanded(child: _QuickOptionCard(option: _options[0])),
              const SizedBox(width: VoxoraSpacing.xs),
              Expanded(child: _QuickOptionCard(option: _options[1])),
            ],
          ),
        ),
        const SizedBox(height: VoxoraSpacing.xs),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _QuickOptionCard(option: _options[2])),
              const SizedBox(width: VoxoraSpacing.xs),
              Expanded(child: _QuickOptionCard(option: _options[3])),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickOption {
  const _QuickOption({
    required this.mode,
    required this.subtitle,
    required this.icon,
  });

  final InterviewMode mode;
  final String subtitle;
  final IconData icon;
}

class _QuickOptionCard extends StatelessWidget {
  const _QuickOptionCard({required this.option});

  final _QuickOption option;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      padding: const EdgeInsets.all(VoxoraSpacing.sm),
      onTap: () => context.go(AppRoutes.setupWithMode(option.mode.name)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: VoxoraColors.surface,
                  borderRadius: VoxoraSpacing.borderRadiusSm,
                  border: Border.all(
                    color: VoxoraColors.border,
                    width: VoxoraSpacing.borderWidth,
                  ),
                ),
                child: Icon(
                  option.icon,
                  size: 16,
                  color: VoxoraColors.textPrimary,
                ),
              ),
              const Spacer(),
              const Icon(
                LucideIcons.arrowUpRight,
                size: 14,
                color: VoxoraColors.textMuted,
              ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.sm),
          Text(
            option.mode.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: VoxoraTypography.titleMedium.copyWith(fontSize: 13.5),
          ),
          const SizedBox(height: 2),
          Text(
            option.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: VoxoraTypography.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _TrendSection extends StatelessWidget {
  const _TrendSection({required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final delta = snapshot.readinessDelta;
    final hasDelta = delta != 0;
    final deltaLabel = delta > 0 ? '+$delta%' : '$delta%';

    return VoxoraCard(
      padding: const EdgeInsets.all(VoxoraSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VoxoraSectionHeader(
            title: 'Readiness trend',
            subtitle: 'Last ${snapshot.trendPoints.length} scored sessions',
            trailing: hasDelta
                ? VoxoraBadge(
                    label: deltaLabel,
                    icon: delta > 0
                        ? LucideIcons.trendingUp
                        : LucideIcons.trendingDown,
                    tone: delta > 0
                        ? VoxoraBadgeTone.success
                        : VoxoraBadgeTone.warning,
                    mono: true,
                  )
                : null,
          ),
          const SizedBox(height: VoxoraSpacing.md),
          ReadinessTrendChart(points: snapshot.trendPoints),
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
                      'Resume status',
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
                label: profile.status.label,
                tone: badgeTone,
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
              message:
                  'Run your first mock viva to unlock readiness scores and turn-by-turn feedback.',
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

  VoxoraBadgeTone get _scoreTone {
    if (session.overallScore >= 85) return VoxoraBadgeTone.success;
    if (session.overallScore >= 75) return VoxoraBadgeTone.neutral;
    return VoxoraBadgeTone.warning;
  }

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
          VoxoraBadge(
            label: VoxoraFormatters.percent(session.overallScore),
            tone: _scoreTone,
            mono: true,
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
        _SkeletonBox(height: 30, widthFactor: 0.62),
        SizedBox(height: VoxoraSpacing.xs),
        _SkeletonBox(height: 16, widthFactor: 0.78),
        SizedBox(height: VoxoraSpacing.md),
        _SkeletonBox(height: 48),
        SizedBox(height: VoxoraSpacing.xl),
        Row(
          children: [
            Expanded(child: _SkeletonBox(height: 68)),
            SizedBox(width: VoxoraSpacing.xs),
            Expanded(child: _SkeletonBox(height: 68)),
            SizedBox(width: VoxoraSpacing.xs),
            Expanded(child: _SkeletonBox(height: 68)),
          ],
        ),
        SizedBox(height: VoxoraSpacing.xl),
        _SkeletonBox(height: 18, widthFactor: 0.35),
        SizedBox(height: VoxoraSpacing.sm),
        Row(
          children: [
            Expanded(child: _SkeletonBox(height: 92)),
            SizedBox(width: VoxoraSpacing.xs),
            Expanded(child: _SkeletonBox(height: 92)),
          ],
        ),
        SizedBox(height: VoxoraSpacing.xs),
        Row(
          children: [
            Expanded(child: _SkeletonBox(height: 92)),
            SizedBox(width: VoxoraSpacing.xs),
            Expanded(child: _SkeletonBox(height: 92)),
          ],
        ),
        SizedBox(height: VoxoraSpacing.xl),
        _SkeletonBox(height: 196),
      ],
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({required this.height, this.widthFactor = 1.0});

  final double height;
  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: VoxoraColors.surface,
          borderRadius: VoxoraSpacing.borderRadiusMd,
          border: Border.all(
            color: VoxoraColors.border,
            width: VoxoraSpacing.borderWidth,
          ),
        ),
      ),
    );
  }
}
