import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/services/voice_service.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/voxora_button.dart';
import '../../../../core/widgets/voxora_notice.dart';
import '../../application/live_interview_controller.dart';
import 'voice_activity.dart';

/// Records, shows, edits, and submits the answer to one question.
class AnswerPanel extends StatefulWidget {
  const AnswerPanel({super.key, required this.state, required this.controller});

  final LiveInterviewState state;
  final LiveInterviewController controller;

  @override
  State<AnswerPanel> createState() => _AnswerPanelState();
}

class _AnswerPanelState extends State<AnswerPanel> {
  late final TextEditingController _text = TextEditingController(
    text: widget.state.draft,
  );

  @override
  void didUpdateWidget(AnswerPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.draft != _text.text) {
      _text.value = TextEditingValue(
        text: widget.state.draft,
        selection: TextSelection.collapsed(offset: widget.state.draft.length),
      );
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  static String _problemMessage(VoiceProblem problem) => switch (problem) {
    VoiceProblem.permissionDenied =>
      'Microphone access is off. Allow it in your browser or phone settings, '
          'or type your answer.',
    VoiceProblem.unsupported =>
      'Speech recognition is not available here, so type your answer.',
    VoiceProblem.interrupted =>
      'Listening stopped unexpectedly. Carry on speaking or type the rest.',
  };

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final controller = widget.controller;
    final problem = state.voiceProblem;
    final timeLeft = state.questionTimeLeft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VoiceActivity(phase: state.phase),
        if (timeLeft != null) ...[
          const SizedBox(height: VoxoraSpacing.sm),
          _AnswerCountdown(timeLeft: timeLeft),
        ],
        const SizedBox(height: VoxoraSpacing.md),
        if (problem != null && state.phase == InterviewPhase.reviewing) ...[
          VoxoraNotice(message: _problemMessage(problem)),
          const SizedBox(height: VoxoraSpacing.md),
        ],
        if (state.phase == InterviewPhase.reviewing)
          Semantics(
            label: 'Your answer',
            child: TextField(
              key: const ValueKey('interview-answer'),
              controller: _text,
              minLines: 4,
              maxLines: 10,
              maxLength: 8000,
              style: VoxoraTypography.bodyLarge,
              textCapitalization: TextCapitalization.sentences,
              onChanged: controller.updateDraft,
              decoration: const InputDecoration(
                hintText: 'Your answer',
                counterText: '',
              ),
            ),
          )
        else if (state.draft.isNotEmpty)
          Text(state.draft, style: VoxoraTypography.bodyLarge),
        const SizedBox(height: VoxoraSpacing.lg),
        ..._actions(state, controller),
      ],
    );
  }

  List<Widget> _actions(
    LiveInterviewState state,
    LiveInterviewController controller,
  ) {
    const gap = SizedBox(height: VoxoraSpacing.xs);
    final skip = VoxoraButton(
      label: 'Skip question',
      variant: VoxoraButtonVariant.ghost,
      expand: true,
      onPressed: controller.skip,
    );
    return switch (state.phase) {
      InterviewPhase.asking => [
        VoxoraButton(
          label: 'Answer now',
          icon: LucideIcons.mic,
          expand: true,
          onPressed: controller.skipSpeech,
        ),
        gap,
        VoxoraButton(
          label: 'Type instead',
          variant: VoxoraButtonVariant.ghost,
          expand: true,
          onPressed: controller.typeInstead,
        ),
      ],
      InterviewPhase.listening => [
        VoxoraButton(
          label: 'Done speaking',
          icon: LucideIcons.check,
          expand: true,
          onPressed: controller.stopAnswering,
        ),
        gap,
        skip,
      ],
      InterviewPhase.reviewing => [
        VoxoraButton(
          label: 'Submit answer',
          icon: LucideIcons.arrowRight,
          expand: true,
          onPressed: state.draft.trim().isEmpty ? null : controller.submit,
        ),
        gap,
        VoxoraButton(
          label: state.draft.trim().isEmpty
              ? 'Answer by voice'
              : 'Add more by voice',
          icon: LucideIcons.mic,
          variant: VoxoraButtonVariant.secondary,
          expand: true,
          onPressed: controller.continueSpeaking,
        ),
        gap,
        skip,
      ],
      InterviewPhase.paused => [
        VoxoraButton(
          label: 'Resume interview',
          icon: LucideIcons.play,
          expand: true,
          onPressed: controller.resume,
        ),
      ],
      _ => const [],
    };
  }
}

/// Pressure-mode countdown for the current answer.
class _AnswerCountdown extends StatelessWidget {
  const _AnswerCountdown({required this.timeLeft});

  static const Duration _urgent = Duration(seconds: 15);

  final Duration timeLeft;

  @override
  Widget build(BuildContext context) {
    final color = timeLeft <= _urgent
        ? VoxoraColors.warning
        : VoxoraColors.textPrimary;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(LucideIcons.timer, size: 16, color: color),
        const SizedBox(width: VoxoraSpacing.xs),
        Text(
          '${VoxoraFormatters.timer(timeLeft)} left',
          style: VoxoraTypography.monoMedium.copyWith(color: color),
        ),
      ],
    );
  }
}
