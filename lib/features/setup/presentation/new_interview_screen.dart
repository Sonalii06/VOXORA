import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config/app_constants.dart';
import '../../../core/mock/sample_data.dart';
import '../../../core/services/interview_models.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/voxora_badge.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_card.dart';
import '../../../core/widgets/voxora_section_header.dart';
import '../application/session_setup_controller.dart';

/// Screen 13 — Start New Interview configuration flow.
class NewInterviewScreen extends ConsumerStatefulWidget {
  const NewInterviewScreen({super.key, this.initialMode});

  final String? initialMode;

  @override
  ConsumerState<NewInterviewScreen> createState() => _NewInterviewScreenState();
}

class _NewInterviewScreenState extends ConsumerState<NewInterviewScreen> {
  final TextEditingController _customTopicController = TextEditingController();
  bool _showCustomTopicField = false;

  @override
  void initState() {
    super.initState();
    final mode = widget.initialMode;
    if (mode != null && mode.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(sessionSetupProvider.notifier).applyModeParam(mode);
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant NewInterviewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialMode != oldWidget.initialMode &&
        widget.initialMode != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref
              .read(sessionSetupProvider.notifier)
              .applyModeParam(widget.initialMode);
        }
      });
    }
  }

  @override
  void dispose() {
    _customTopicController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(sessionSetupProvider);
    final controller = ref.read(sessionSetupProvider.notifier);
    final topics = VoxoraSampleData.topicsForMode(config.mode);

    return ColoredBox(
      color: VoxoraColors.background,
      child: ListView(
        padding: VoxoraSpacing.screenInsets,
        children: [
          Text(
            'Start new interview',
            style: VoxoraTypography.headlineMedium,
          ),
          const SizedBox(height: VoxoraSpacing.xxs),
          Text(
            'Choose your format, focus area, and pacing rules.',
            style: VoxoraTypography.bodyMedium,
          ),
          const SizedBox(height: VoxoraSpacing.lg),

          // 1. Interview Type
          const VoxoraSectionHeader(
            title: 'Interview type',
            subtitle: 'Select one simulation format',
          ),
          const SizedBox(height: VoxoraSpacing.sm),
          _ModeSelectorGrid(
            selectedMode: config.mode,
            onSelect: (mode) {
              setState(() => _showCustomTopicField = false);
              _customTopicController.clear();
              controller.selectMode(mode);
            },
          ),
          const SizedBox(height: VoxoraSpacing.sm),

          // Contextual attachment shortcut (Repository for defence, Resume otherwise)
          _AttachmentShortcutCard(mode: config.mode),
          const SizedBox(height: VoxoraSpacing.xl),

          // 2. Topic Selection
          VoxoraSectionHeader(
            title: 'Focus topic',
            subtitle: 'Tailored to ${config.mode.label.toLowerCase()} rounds',
            trailing: TextButton(
              onPressed: () {
                setState(() {
                  _showCustomTopicField = !_showCustomTopicField;
                });
              },
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(
                  horizontal: VoxoraSpacing.xs,
                ),
              ),
              child: Text(
                _showCustomTopicField ? 'Presets' : 'Custom',
                style: VoxoraTypography.labelMedium.copyWith(
                  color: VoxoraColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: VoxoraSpacing.sm),
          if (_showCustomTopicField)
            TextField(
              controller: _customTopicController,
              style: VoxoraTypography.bodyLarge,
              textInputAction: TextInputAction.done,
              onChanged: controller.selectTopic,
              decoration: InputDecoration(
                hintText: 'e.g., Distributed Caching, Raft Consensus',
                prefixIcon: const Icon(LucideIcons.pencil, size: 16),
                suffixIcon: _customTopicController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(LucideIcons.x, size: 16),
                        onPressed: () {
                          _customTopicController.clear();
                          controller.selectTopic(topics.first);
                          setState(() {});
                        },
                      )
                    : null,
              ),
            )
          else
            Wrap(
              spacing: VoxoraSpacing.xs,
              runSpacing: VoxoraSpacing.xs,
              children: [
                for (final topic in topics)
                  _SelectableChip(
                    label: topic,
                    selected: config.topic == topic,
                    onTap: () => controller.selectTopic(topic),
                  ),
              ],
            ),
          const SizedBox(height: VoxoraSpacing.xl),

          // 3. Difficulty
          const VoxoraSectionHeader(
            title: 'Difficulty',
            subtitle: 'Controls probing depth and rubric strictness',
          ),
          const SizedBox(height: VoxoraSpacing.sm),
          _DifficultySelector(
            selected: config.difficulty,
            onSelect: controller.selectDifficulty,
          ),
          const SizedBox(height: VoxoraSpacing.xl),

          // 4. Duration & Questions
          const VoxoraSectionHeader(
            title: 'Duration & length',
            subtitle: 'Target pacing for the live voice session',
          ),
          const SizedBox(height: VoxoraSpacing.sm),
          VoxoraCard(
            level: VoxoraSurfaceLevel.surface,
            padding: const EdgeInsets.all(VoxoraSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      LucideIcons.clock,
                      size: 14,
                      color: VoxoraColors.textMuted,
                    ),
                    const SizedBox(width: VoxoraSpacing.xs),
                    Text(
                      'Target duration',
                      style: VoxoraTypography.labelMedium,
                    ),
                  ],
                ),
                const SizedBox(height: VoxoraSpacing.xs),
                Row(
                  children: [
                    for (
                      var i = 0;
                      i < SessionSetupController.durationOptions.length;
                      i++
                    ) ...[
                      Expanded(
                        child: _MonoOptionPill(
                          label: VoxoraFormatters.durationLabel(
                            SessionSetupController.durationOptions[i],
                          ),
                          selected:
                              config.targetDuration ==
                              SessionSetupController.durationOptions[i],
                          onTap: () => controller.selectDuration(
                            SessionSetupController.durationOptions[i],
                          ),
                        ),
                      ),
                      if (i < SessionSetupController.durationOptions.length - 1)
                        const SizedBox(width: VoxoraSpacing.xs),
                    ],
                  ],
                ),
                const SizedBox(height: VoxoraSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: VoxoraSpacing.md),
                Row(
                  children: [
                    const Icon(
                      LucideIcons.listChecks,
                      size: 14,
                      color: VoxoraColors.textMuted,
                    ),
                    const SizedBox(width: VoxoraSpacing.xs),
                    Text(
                      'Question count',
                      style: VoxoraTypography.labelMedium,
                    ),
                  ],
                ),
                const SizedBox(height: VoxoraSpacing.xs),
                Row(
                  children: [
                    for (
                      var i = 0;
                      i < SessionSetupController.questionOptions.length;
                      i++
                    ) ...[
                      Expanded(
                        child: _MonoOptionPill(
                          label: '${SessionSetupController.questionOptions[i]} Qs',
                          selected:
                              config.targetQuestions ==
                              SessionSetupController.questionOptions[i],
                          onTap: () => controller.selectQuestionCount(
                            SessionSetupController.questionOptions[i],
                          ),
                        ),
                      ),
                      if (i < SessionSetupController.questionOptions.length - 1)
                        const SizedBox(width: VoxoraSpacing.xs),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: VoxoraSpacing.xl),

          // 5. Question Preferences
          VoxoraSectionHeader(
            title: 'Question preferences',
            subtitle: 'Quick toggles before briefing',
            trailing: TextButton(
              onPressed: () => context.push(AppRoutes.preferences),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(
                  horizontal: VoxoraSpacing.xs,
                ),
              ),
              child: Text(
                'More',
                style: VoxoraTypography.labelMedium.copyWith(
                  color: VoxoraColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: VoxoraSpacing.sm),
          VoxoraCard(
            level: VoxoraSurfaceLevel.surface,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _PreferenceSwitchTile(
                  icon: LucideIcons.gitMerge,
                  title: 'Follow-up probing',
                  subtitle: 'Ask adaptive follow-ups on weak or vague points',
                  value: config.followUpProbing,
                  onChanged: controller.toggleFollowUpProbing,
                ),
                const Divider(height: 1),
                _PreferenceSwitchTile(
                  icon: LucideIcons.timer,
                  title: 'Pressure timer',
                  subtitle: 'Show prominent countdown with warning indicators',
                  value: config.pressureMode,
                  onChanged: controller.togglePressureMode,
                ),
                const Divider(height: 1),
                _PreferenceSwitchTile(
                  icon: LucideIcons.fileText,
                  title: 'Use resume context',
                  subtitle:
                      'Reference ${VoxoraSampleData.activeResume.fileName}',
                  value: config.useResumeContext,
                  onChanged: controller.toggleUseResumeContext,
                ),
                const Divider(height: 1),
                _PreferenceSwitchTile(
                  icon: LucideIcons.lightbulb,
                  title: 'Hints when paused',
                  subtitle: 'Allow brief structural hints during pauses',
                  value: config.allowHints,
                  onChanged: controller.toggleAllowHints,
                ),
              ],
            ),
          ),
          const SizedBox(height: VoxoraSpacing.xl),

          // 6. Summary & CTA
          VoxoraCard(
            padding: const EdgeInsets.all(VoxoraSpacing.sm),
            borderColor: VoxoraColors.primaryBorder,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('READY SUMMARY', style: VoxoraTypography.monoSmall),
                    const Spacer(),
                    if (config.pressureMode)
                      const VoxoraBadge(
                        label: 'Pressure',
                        tone: VoxoraBadgeTone.warning,
                        icon: LucideIcons.timer,
                      ),
                  ],
                ),
                const SizedBox(height: VoxoraSpacing.xs),
                Text(
                  '${config.mode.title} · ${config.topic}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: VoxoraTypography.titleMedium.copyWith(fontSize: 14),
                ),
                const SizedBox(height: VoxoraSpacing.xxs),
                Text(
                  '${config.difficulty.label} · '
                  '${VoxoraFormatters.durationLabel(config.targetDuration)} · '
                  '${config.targetQuestions} questions',
                  style: VoxoraTypography.monoSmall.copyWith(
                    color: VoxoraColors.textSecondary,
                  ),
                ),
                const SizedBox(height: VoxoraSpacing.md),
                VoxoraButton(
                  label: 'Continue to briefing',
                  icon: LucideIcons.arrowRight,
                  expand: true,
                  onPressed: () => context.push(AppRoutes.briefing),
                ),
              ],
            ),
          ),
          const SizedBox(height: VoxoraSpacing.md),
        ],
      ),
    );
  }
}

class _ModeSelectorGrid extends StatelessWidget {
  const _ModeSelectorGrid({
    required this.selectedMode,
    required this.onSelect,
  });

  final InterviewMode selectedMode;
  final ValueChanged<InterviewMode> onSelect;

  static IconData _iconForMode(InterviewMode mode) {
    return switch (mode) {
      InterviewMode.viva => LucideIcons.graduationCap,
      InterviewMode.technical => LucideIcons.code,
      InterviewMode.placement => LucideIcons.briefcase,
      InterviewMode.projectDefence => LucideIcons.gitBranch,
    };
  }

  static String _subtitleForMode(InterviewMode mode) {
    return switch (mode) {
      InterviewMode.viva => 'Core CS & academic viva',
      InterviewMode.technical => 'DSA, systems & APIs',
      InterviewMode.placement => 'Role-specific & HR',
      InterviewMode.projectDefence => 'Codebase walkthrough',
    };
  }

  @override
  Widget build(BuildContext context) {
    const modes = InterviewMode.values;
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ModeTile(
                  mode: modes[0],
                  icon: _iconForMode(modes[0]),
                  subtitle: _subtitleForMode(modes[0]),
                  selected: selectedMode == modes[0],
                  onTap: () => onSelect(modes[0]),
                ),
              ),
              const SizedBox(width: VoxoraSpacing.xs),
              Expanded(
                child: _ModeTile(
                  mode: modes[1],
                  icon: _iconForMode(modes[1]),
                  subtitle: _subtitleForMode(modes[1]),
                  selected: selectedMode == modes[1],
                  onTap: () => onSelect(modes[1]),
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
                child: _ModeTile(
                  mode: modes[2],
                  icon: _iconForMode(modes[2]),
                  subtitle: _subtitleForMode(modes[2]),
                  selected: selectedMode == modes[2],
                  onTap: () => onSelect(modes[2]),
                ),
              ),
              const SizedBox(width: VoxoraSpacing.xs),
              Expanded(
                child: _ModeTile(
                  mode: modes[3],
                  icon: _iconForMode(modes[3]),
                  subtitle: _subtitleForMode(modes[3]),
                  selected: selectedMode == modes[3],
                  onTap: () => onSelect(modes[3]),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.mode,
    required this.icon,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final InterviewMode mode;
  final IconData icon;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      level: selected ? VoxoraSurfaceLevel.card : VoxoraSurfaceLevel.surface,
      borderColor: selected ? VoxoraColors.primary : VoxoraColors.border,
      padding: const EdgeInsets.all(VoxoraSpacing.sm),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? VoxoraColors.primary
                    : VoxoraColors.textSecondary,
              ),
              const Spacer(),
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? VoxoraColors.primary
                        : VoxoraColors.border,
                    width: selected ? 4 : 1.25,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.sm),
          Text(
            mode.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: VoxoraTypography.titleMedium.copyWith(
              fontSize: 13.5,
              color: selected
                  ? VoxoraColors.textPrimary
                  : VoxoraColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: VoxoraTypography.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _AttachmentShortcutCard extends StatelessWidget {
  const _AttachmentShortcutCard({required this.mode});

  final InterviewMode mode;

  @override
  Widget build(BuildContext context) {
    final isDefence = mode == InterviewMode.projectDefence;
    return VoxoraCard(
      level: VoxoraSurfaceLevel.surface,
      padding: const EdgeInsets.symmetric(
        horizontal: VoxoraSpacing.sm,
        vertical: VoxoraSpacing.sm,
      ),
      onTap: () => context.push(
        isDefence ? AppRoutes.repository : AppRoutes.resume,
      ),
      child: Row(
        children: [
          Icon(
            isDefence ? LucideIcons.folderGit2 : LucideIcons.fileText,
            size: 16,
            color: VoxoraColors.textSecondary,
          ),
          const SizedBox(width: VoxoraSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDefence ? 'Attach project repository' : 'Resume context',
                  style: VoxoraTypography.labelLarge.copyWith(fontSize: 13),
                ),
                Text(
                  isDefence
                      ? 'Optional GitHub link or ZIP for codebase questions'
                      : VoxoraSampleData.activeResume.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: VoxoraTypography.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: VoxoraSpacing.xs),
          VoxoraBadge(
            label: isDefence ? 'Attach' : 'Ready',
            tone: isDefence
                ? VoxoraBadgeTone.neutral
                : VoxoraBadgeTone.success,
          ),
          const SizedBox(width: 2),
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

class _SelectableChip extends StatelessWidget {
  const _SelectableChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? VoxoraColors.primarySubtle : VoxoraColors.surface,
      borderRadius: VoxoraSpacing.borderRadiusPill,
      child: InkWell(
        onTap: onTap,
        borderRadius: VoxoraSpacing.borderRadiusPill,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: VoxoraSpacing.sm,
            vertical: VoxoraSpacing.xs,
          ),
          decoration: BoxDecoration(
            borderRadius: VoxoraSpacing.borderRadiusPill,
            border: Border.all(
              color: selected
                  ? VoxoraColors.primaryBorder
                  : VoxoraColors.border,
              width: VoxoraSpacing.borderWidth,
            ),
          ),
          child: Text(
            label,
            style: VoxoraTypography.labelMedium.copyWith(
              color: selected
                  ? VoxoraColors.primary
                  : VoxoraColors.textSecondary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _DifficultySelector extends StatelessWidget {
  const _DifficultySelector({
    required this.selected,
    required this.onSelect,
  });

  final InterviewDifficulty selected;
  final ValueChanged<InterviewDifficulty> onSelect;

  static String _descriptionFor(InterviewDifficulty level) {
    return switch (level) {
      InterviewDifficulty.foundational =>
        'Core definitions and guided conceptual questions.',
      InterviewDifficulty.intermediate =>
        'Balanced trade-offs, practical scenarios, and follow-ups.',
      InterviewDifficulty.rigorous =>
        'Deep edge-case probing with strict placement-bar scoring.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(VoxoraSpacing.xxs),
          decoration: BoxDecoration(
            color: VoxoraColors.surface,
            borderRadius: VoxoraSpacing.borderRadiusSm,
            border: Border.all(
              color: VoxoraColors.border,
              width: VoxoraSpacing.borderWidth,
            ),
          ),
          child: Row(
            children: [
              for (final level in InterviewDifficulty.values)
                Expanded(
                  child: Material(
                    color: selected == level
                        ? VoxoraColors.card
                        : Colors.transparent,
                    borderRadius: VoxoraSpacing.borderRadiusXs,
                    child: InkWell(
                      onTap: () => onSelect(level),
                      borderRadius: VoxoraSpacing.borderRadiusXs,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 40),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: VoxoraSpacing.xxs,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: VoxoraSpacing.borderRadiusXs,
                          border: Border.all(
                            color: selected == level
                                ? VoxoraColors.primaryBorder
                                : Colors.transparent,
                            width: VoxoraSpacing.borderWidth,
                          ),
                        ),
                        child: Text(
                          level.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: VoxoraTypography.labelMedium.copyWith(
                            fontSize: 12,
                            color: selected == level
                                ? VoxoraColors.primary
                                : VoxoraColors.textSecondary,
                            fontWeight: selected == level
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: VoxoraSpacing.xs),
        Text(
          _descriptionFor(selected),
          style: VoxoraTypography.bodySmall,
        ),
      ],
    );
  }
}

class _MonoOptionPill extends StatelessWidget {
  const _MonoOptionPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? VoxoraColors.primarySubtle : VoxoraColors.card,
      borderRadius: VoxoraSpacing.borderRadiusSm,
      child: InkWell(
        onTap: onTap,
        borderRadius: VoxoraSpacing.borderRadiusSm,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: VoxoraSpacing.borderRadiusSm,
            border: Border.all(
              color: selected
                  ? VoxoraColors.primaryBorder
                  : VoxoraColors.border,
              width: VoxoraSpacing.borderWidth,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: VoxoraTypography.monoMedium.copyWith(
              fontSize: 12.5,
              color: selected
                  ? VoxoraColors.primary
                  : VoxoraColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _PreferenceSwitchTile extends StatelessWidget {
  const _PreferenceSwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: VoxoraSpacing.sm,
          vertical: VoxoraSpacing.sm,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: value ? VoxoraColors.primary : VoxoraColors.textMuted,
            ),
            const SizedBox(width: VoxoraSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: VoxoraTypography.titleMedium.copyWith(fontSize: 13.5),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VoxoraTypography.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: VoxoraSpacing.xs),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: VoxoraColors.primary,
              activeTrackColor: VoxoraColors.primarySubtle,
              inactiveThumbColor: VoxoraColors.textMuted,
              inactiveTrackColor: VoxoraColors.card,
            ),
          ],
        ),
      ),
    );
  }
}
