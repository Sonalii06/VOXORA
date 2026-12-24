import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/services/interview_models.dart';
import '../../../../core/services/settings_repository.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/voxora_switch_tile.dart';
import '../../../setup/application/session_setup_controller.dart';
import 'settings_section.dart';

/// Preferences that pre-fill the New Interview screen.
class InterviewDefaultsSection extends StatelessWidget {
  const InterviewDefaultsSection({
    super.key,
    this.title = 'Interview defaults',
    this.subtitle = 'Changing these restarts any setup in progress',
    required this.defaults,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final InterviewDefaults defaults;

  /// Receives an update to apply to the latest saved defaults.
  final ValueChanged<InterviewDefaults Function(InterviewDefaults current)>
  onChanged;

  @override
  Widget build(BuildContext context) {
    return SettingsSection(
      title: title,
      subtitle: subtitle,
      children: [
        SettingsChoiceRow<InterviewDifficulty>(
          icon: LucideIcons.gauge,
          title: 'Difficulty',
          value: defaults.difficulty,
          options: InterviewDifficulty.values,
          labelOf: (difficulty) => difficulty.label,
          onSelected: (difficulty) =>
              onChanged((d) => d.copyWith(difficulty: difficulty)),
        ),
        SettingsChoiceRow<Duration>(
          icon: LucideIcons.clock,
          title: 'Duration',
          value: defaults.targetDuration,
          options: SessionSetupController.durationOptions,
          labelOf: VoxoraFormatters.durationLabel,
          onSelected: (duration) =>
              onChanged((d) => d.copyWith(targetDuration: duration)),
        ),
        SettingsChoiceRow<int>(
          icon: LucideIcons.listChecks,
          title: 'Questions',
          value: defaults.targetQuestions,
          options: SessionSetupController.questionOptions,
          labelOf: (count) => '$count',
          onSelected: (count) =>
              onChanged((d) => d.copyWith(targetQuestions: count)),
        ),
        VoxoraSwitchTile(
          icon: LucideIcons.gitMerge,
          title: 'Follow-up probing',
          subtitle: 'Ask follow-ups on weak or vague points',
          value: defaults.followUpProbing,
          onChanged: (value) =>
              onChanged((d) => d.copyWith(followUpProbing: value)),
        ),
        VoxoraSwitchTile(
          icon: LucideIcons.timer,
          title: 'Pressure timer',
          subtitle: 'Start with the countdown turned on',
          value: defaults.pressureMode,
          onChanged: (value) =>
              onChanged((d) => d.copyWith(pressureMode: value)),
        ),
        VoxoraSwitchTile(
          icon: LucideIcons.fileText,
          title: 'Use resume context',
          subtitle: 'Base questions on your active resume',
          value: defaults.useResumeContext,
          onChanged: (value) =>
              onChanged((d) => d.copyWith(useResumeContext: value)),
        ),
        VoxoraSwitchTile(
          icon: LucideIcons.lightbulb,
          title: 'Hints when paused',
          subtitle: 'Allow brief hints during pauses',
          value: defaults.allowHints,
          onChanged: (value) => onChanged((d) => d.copyWith(allowHints: value)),
        ),
      ],
    );
  }
}
