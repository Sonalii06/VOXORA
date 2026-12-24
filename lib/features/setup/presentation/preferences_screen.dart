import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/layout/voxora_breakpoints.dart';
import '../../../core/services/interview_models.dart';
import '../../../core/services/settings_repository.dart';
import '../../../core/state/app_settings_controller.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/widgets/voxora_back_button.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_feedback.dart';
import '../../settings/presentation/widgets/interview_defaults_section.dart';
import '../application/session_setup_controller.dart';
import '../../../core/widgets/voxora_page.dart';

/// Screen 16 — Interview Preferences for the interview being set up.
class PreferencesScreen extends ConsumerWidget {
  const PreferencesScreen({super.key});

  static InterviewDefaults _defaultsOf(SessionConfiguration c) =>
      InterviewDefaults(
        difficulty: c.difficulty,
        targetDuration: c.targetDuration,
        targetQuestions: c.targetQuestions,
        followUpProbing: c.followUpProbing,
        pressureMode: c.pressureMode,
        useResumeContext: c.useResumeContext,
        allowHints: c.allowHints,
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configuration = ref.watch(sessionSetupProvider);
    final current = _defaultsOf(configuration);
    final saved = ref.watch(interviewDefaultsProvider);

    Future<void> saveAsDefault() async {
      final (mode, topic) = (configuration.mode, configuration.topic);
      try {
        await ref
            .read(appSettingsProvider.notifier)
            .change((s) => s.copyWith(interviewDefaults: current));
        // Changing defaults restarts the setup; put this one back.
        ref.read(sessionSetupProvider.notifier)
          ..selectMode(mode)
          ..selectTopic(topic);
        if (context.mounted) showVoxoraMessage(context, 'Saved as default');
      } catch (_) {
        if (context.mounted) {
          showVoxoraMessage(context, 'That change could not be saved.');
        }
      }
    }

    return Scaffold(
      backgroundColor: VoxoraColors.background,
      appBar: AppBar(
        leading: const VoxoraBackButton(),
        title: const Text('Preferences', style: VoxoraTypography.titleLarge),
      ),
      body: VoxoraPageBody(
        child: LayoutBuilder(
          builder: (context, constraints) => ListView(
            padding: VoxoraBreakpoints.pageInsets(
              constraints.maxWidth,
              maxContentWidth: 720,
            ),
            children: [
              InterviewDefaultsSection(
                title: 'This interview',
                subtitle:
                    '${configuration.mode.title} · ${configuration.topic}',
                defaults: current,
                onChanged: (update) => ref
                    .read(sessionSetupProvider.notifier)
                    .applyPreferences(update(current)),
              ),
              const SizedBox(height: VoxoraSpacing.lg),
              VoxoraButton(
                label: 'Done',
                expand: true,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(height: VoxoraSpacing.xs),
              VoxoraButton(
                label: 'Use for every new interview',
                variant: VoxoraButtonVariant.ghost,
                expand: true,
                onPressed: current == saved ? null : saveAsDefault,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
