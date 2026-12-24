import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/layout/voxora_breakpoints.dart';
import '../../../core/mock/mock_services.dart';
import '../../../core/services/interview_engine.dart';
import '../../../core/services/repository_analysis.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/widgets/voxora_back_button.dart';
import '../../../core/widgets/voxora_badge.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_card.dart';
import '../../../core/widgets/voxora_empty_state.dart';
import '../../../core/widgets/voxora_feedback.dart';
import '../../../core/widgets/voxora_notice.dart';
import '../../../core/widgets/voxora_section_header.dart';
import '../../../core/widgets/voxora_skeleton_box.dart';
import '../application/repository_controller.dart';
import '../../../core/widgets/voxora_page.dart';

/// Screen 15 — GitHub repository connection and analysis.
class RepositoryScreen extends ConsumerStatefulWidget {
  const RepositoryScreen({super.key});

  @override
  ConsumerState<RepositoryScreen> createState() => _RepositoryScreenState();
}

class _RepositoryScreenState extends ConsumerState<RepositoryScreen> {
  final TextEditingController _url = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    if (_busy) return;
    final url = _url.text.trim();
    if (!url.contains('github.com/')) {
      setState(() => _error = 'Enter a link like github.com/you/project.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(activeRepositoryProvider.notifier).analyze(url);
      if (mounted) _url.clear();
    } on InterviewException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    try {
      await ref.read(activeRepositoryProvider.notifier).remove();
    } catch (_) {
      if (mounted) {
        showVoxoraMessage(context, 'The repository could not be removed.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = ref.watch(repositoryAnalysisRepositoryProvider).isDemo;
    final repository = ref.watch(activeRepositoryProvider);

    return Scaffold(
      backgroundColor: VoxoraColors.background,
      appBar: AppBar(
        leading: const VoxoraBackButton(),
        title: const Text('Repository', style: VoxoraTypography.titleLarge),
      ),
      body: VoxoraPageBody(
        child: isDemo
            ? const VoxoraEmptyState(
                icon: LucideIcons.gitBranch,
                title: 'Not available in demo mode',
                message:
                    'Repository analysis needs the VOXORA server. Project '
                    'defence still works with general questions.',
              )
            : LayoutBuilder(
                builder: (context, constraints) => ListView(
                  padding: VoxoraBreakpoints.pageInsets(
                    constraints.maxWidth,
                    maxContentWidth: 760,
                  ),
                  children: [
                    const Text(
                      'Defend your own code',
                      style: VoxoraTypography.headlineMedium,
                    ),
                    const SizedBox(height: VoxoraSpacing.xxs),
                    const Text(
                      'Add a public GitHub repository and project defence '
                      'questions will be about what is in it.',
                      style: VoxoraTypography.bodyMedium,
                    ),
                    const SizedBox(height: VoxoraSpacing.lg),
                    TextField(
                      key: const ValueKey('repository-url'),
                      controller: _url,
                      enabled: !_busy,
                      style: VoxoraTypography.bodyLarge,
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      onSubmitted: (_) => _analyze(),
                      decoration: InputDecoration(
                        labelText: 'Repository link',
                        hintText: 'github.com/you/project',
                        errorText: _error,
                        errorMaxLines: 3,
                      ),
                    ),
                    const SizedBox(height: VoxoraSpacing.sm),
                    VoxoraButton(
                      label: _busy ? 'Reading the code…' : 'Analyse repository',
                      expand: true,
                      onPressed: _busy ? null : _analyze,
                    ),
                    const SizedBox(height: VoxoraSpacing.xl),
                    repository.when(
                      loading: () => const VoxoraSkeletonBox(height: 180),
                      error: (error, _) => VoxoraEmptyState(
                        icon: LucideIcons.circleAlert,
                        title: 'Could not load your repository',
                        message: 'Check your connection and try again.',
                        action: VoxoraButton(
                          label: 'Retry',
                          onPressed: () =>
                              ref.invalidate(activeRepositoryProvider),
                        ),
                      ),
                      data: (analysis) => analysis == null
                          ? const SizedBox.shrink()
                          : _Analysis(analysis: analysis, onRemove: _remove),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Analysis extends StatelessWidget {
  const _Analysis({required this.analysis, required this.onRemove});

  final RepositoryAnalysis analysis;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final fileCount = analysis.filesRead.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VoxoraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              VoxoraSectionHeader(
                title: analysis.fullName,
                trailing: IconButton(
                  onPressed: onRemove,
                  icon: const Icon(LucideIcons.trash2, size: 18),
                  tooltip: 'Remove repository',
                ),
              ),
              const SizedBox(height: VoxoraSpacing.xs),
              Text(analysis.summary, style: VoxoraTypography.bodyMedium),
              if (analysis.stack.isNotEmpty) ...[
                const SizedBox(height: VoxoraSpacing.md),
                Wrap(
                  spacing: VoxoraSpacing.xs,
                  runSpacing: VoxoraSpacing.xs,
                  children: [
                    for (final item in analysis.stack) VoxoraBadge(label: item),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: VoxoraSpacing.sm),
        VoxoraNotice(
          message:
              'Based on $fileCount key ${fileCount == 1 ? 'file' : 'files'}, '
              'not the whole repository.',
        ),
        const SizedBox(height: VoxoraSpacing.md),
        _ListCard(
          title: 'Main parts',
          items: [
            for (final part in analysis.components)
              '${part.path}: ${part.purpose}',
          ],
        ),
        const SizedBox(height: VoxoraSpacing.md),
        _ListCard(title: 'Be ready to discuss', items: analysis.talkingPoints),
      ],
    );
  }
}

class _ListCard extends StatelessWidget {
  const _ListCard({required this.title, required this.items});

  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return VoxoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VoxoraSectionHeader(title: title),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(top: VoxoraSpacing.sm),
              child: Text(item, style: VoxoraTypography.bodyMedium),
            ),
        ],
      ),
    );
  }
}
