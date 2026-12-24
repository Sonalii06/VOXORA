import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config/app_constants.dart';
import '../../../core/layout/voxora_breakpoints.dart';
import '../../../core/mock/mock_services.dart';
import '../../../core/services/interview_models.dart';
import '../../../core/state/session_history_controller.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_empty_state.dart';
import '../../../core/widgets/voxora_notice.dart';
import '../../../core/widgets/voxora_skeleton_box.dart';
import '../application/history_filter_controller.dart';
import 'widgets/history_filter_bar.dart';
import 'widgets/session_history_card.dart';

/// Screen 09 — Interview History.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(historyFilterProvider).query,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    ref.read(historyFilterProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final sessionsAsync = ref.watch(filteredSessionsProvider);

    return ColoredBox(
      color: VoxoraColors.background,
      child: sessionsAsync.when(
        loading: () => const _HistoryLoadingState(),
        error: (error, _) => VoxoraEmptyState(
          icon: LucideIcons.circleAlert,
          title: 'Could not load history',
          message: 'Your past sessions are unavailable right now.',
          action: VoxoraButton(
            label: 'Retry',
            icon: LucideIcons.refreshCw,
            onPressed: () => ref.invalidate(sessionRecordsProvider),
          ),
        ),
        data: (visible) {
          final total = ref.watch(sessionHistoryProvider).length;
          if (total == 0) return const _NoSessionsState();
          return _HistoryContent(
            visible: visible,
            total: total,
            searchController: _searchController,
            onClearFilters: _clearFilters,
          );
        },
      ),
    );
  }
}

class _HistoryContent extends ConsumerWidget {
  const _HistoryContent({
    required this.visible,
    required this.total,
    required this.searchController,
    required this.onClearFilters,
  });

  final List<InterviewSessionRecord> visible;
  final int total;
  final TextEditingController searchController;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDemo = ref.watch(sessionHistoryRepositoryProvider).isDemo;
    final countLabel = visible.length == total
        ? '$total ${total == 1 ? 'session' : 'sessions'}'
        : '${visible.length} of $total sessions';

    return RefreshIndicator(
      color: VoxoraColors.primary,
      backgroundColor: VoxoraColors.card,
      onRefresh: () async {
        ref.invalidate(sessionRecordsProvider);
        await ref.read(sessionRecordsProvider.future);
      },
      child: LayoutBuilder(
        builder: (context, constraints) => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: VoxoraBreakpoints.pageInsets(constraints.maxWidth),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Interview history',
                          style: VoxoraTypography.headlineMedium,
                        ),
                        const SizedBox(height: VoxoraSpacing.xxs),
                        Text(countLabel, style: VoxoraTypography.bodyMedium),
                        const SizedBox(height: VoxoraSpacing.lg),
                        if (isDemo) ...[
                          const VoxoraNotice(
                            message:
                                'Sample sessions are shown until live '
                                'interviews are connected.',
                          ),
                          const SizedBox(height: VoxoraSpacing.md),
                        ],
                        HistoryFilterBar(
                          searchController: searchController,
                          onClearFilters: onClearFilters,
                        ),
                        const SizedBox(height: VoxoraSpacing.md),
                      ],
                    ),
                  ),
                  if (visible.isEmpty)
                    SliverToBoxAdapter(
                      child: VoxoraEmptyState(
                        icon: LucideIcons.searchX,
                        title: 'No matching sessions',
                        message:
                            'Try another topic, interview type, or status.',
                        action: VoxoraButton(
                          label: 'Show all sessions',
                          variant: VoxoraButtonVariant.secondary,
                          onPressed: onClearFilters,
                        ),
                      ),
                    )
                  else
                    SliverList.separated(
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final session = visible[index];
                        return SessionHistoryCard(
                          key: ValueKey(session.id),
                          session: session,
                          onTap: () =>
                              context.push(AppRoutes.feedbackFor(session.id)),
                        );
                      },
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: VoxoraSpacing.xs),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoSessionsState extends StatelessWidget {
  const _NoSessionsState();

  @override
  Widget build(BuildContext context) {
    return VoxoraEmptyState(
      icon: LucideIcons.history,
      title: 'No interviews yet',
      message:
          'Finish a mock interview and it will appear here with its score '
          'and feedback.',
      action: VoxoraButton(
        label: 'Start first interview',
        icon: LucideIcons.mic,
        onPressed: () => context.go(AppRoutes.setup),
      ),
    );
  }
}

class _HistoryLoadingState extends StatelessWidget {
  const _HistoryLoadingState();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: VoxoraBreakpoints.pageInsets(constraints.maxWidth),
        children: [
          const VoxoraSkeletonBox(height: 28, widthFactor: 0.5),
          const SizedBox(height: VoxoraSpacing.lg),
          const VoxoraSkeletonBox(height: 48),
          const SizedBox(height: VoxoraSpacing.md),
          for (var i = 0; i < 5; i++) ...[
            const VoxoraSkeletonBox(height: 92),
            const SizedBox(height: VoxoraSpacing.xs),
          ],
        ],
      ),
    );
  }
}
