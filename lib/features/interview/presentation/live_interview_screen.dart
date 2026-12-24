import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config/app_constants.dart';
import '../../../core/layout/voxora_breakpoints.dart';
import '../../../core/mock/mock_services.dart';
import '../../../core/state/screen_awake.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_empty_state.dart';
import '../application/live_interview_controller.dart';
import 'widgets/answer_panel.dart';
import 'widgets/interview_header.dart';
import 'widgets/question_card.dart';
import '../../../core/widgets/voxora_page.dart';
import '../../../core/widgets/dots/dot_meters.dart';

/// Screens 18 and 19 — Live Voice Interview, with optional pressure timer.
class LiveInterviewScreen extends ConsumerStatefulWidget {
  const LiveInterviewScreen({super.key, this.sessionId});

  /// An unfinished interview to resume, or `null` to start a new one.
  final String? sessionId;

  @override
  ConsumerState<LiveInterviewScreen> createState() =>
      _LiveInterviewScreenState();
}

class _LiveInterviewScreenState extends ConsumerState<LiveInterviewScreen> {
  late final AppLifecycleListener _lifecycle;
  late final Future<void> Function(bool) _keepAwake;

  LiveInterviewController get _controller =>
      ref.read(liveInterviewProvider.notifier);

  @override
  void initState() {
    super.initState();
    _keepAwake = ref.read(keepScreenAwakeProvider);
    unawaited(_keepAwake(true));
    // Calls and app switches must not leave the microphone running.
    _lifecycle = AppLifecycleListener(onHide: () => _controller.pause());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_controller.begin(sessionId: widget.sessionId));
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_keepAwake(false));
    super.dispose();
  }

  Future<void> _confirmExit() async {
    final state = ref.read(liveInterviewProvider);
    if (state.progress == null || state.isOver) return _close();
    if (state.phase == InterviewPhase.submitting ||
        state.phase == InterviewPhase.finishing) {
      return;
    }
    await _controller.pause();
    if (!mounted) return;
    final canResumeLater = !ref.read(interviewEngineProvider).isDemo;
    final choice = await showDialog<_ExitChoice>(
      context: context,
      builder: (context) => _ExitDialog(
        canResumeLater: canResumeLater,
        canScore: state.hasAnswers && !state.failedWhileFinishing,
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case null || _ExitChoice.stay:
        await _controller.resume();
      case _ExitChoice.finish:
        await _controller.finishNow();
      case _ExitChoice.later:
        await _controller.leave();
        if (mounted) _close();
      case _ExitChoice.discard:
        await _controller.discard();
    }
  }

  void _close() => context.go(AppRoutes.home);

  @override
  Widget build(BuildContext context) {
    ref.listen(liveInterviewProvider.select((s) => s.phase), (_, phase) {
      final sessionId = ref.read(liveInterviewProvider).progress?.sessionId;
      if (phase == InterviewPhase.completed && sessionId != null) {
        context.go(AppRoutes.home);
        context.push(AppRoutes.feedbackFor(sessionId));
      } else if (phase == InterviewPhase.discarded) {
        _close();
      }
    });
    final state = ref.watch(liveInterviewProvider);

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmExit());
      },
      child: Scaffold(
        backgroundColor: VoxoraColors.background,
        body: VoxoraPageBody(
          child: Column(
            children: [
              InterviewHeader(state: state, onClose: _confirmExit),
              Expanded(child: _body(state)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(LiveInterviewState state) {
    return switch (state.phase) {
      InterviewPhase.preparing => const _Working(
        title: 'Preparing your interview',
        message: 'Writing the first question.',
      ),
      InterviewPhase.finishing => const _Working(
        title: 'Evaluating your answers',
        message: 'This can take up to a minute. Your answers are saved.',
      ),
      InterviewPhase.failed => _Failed(
        state: state,
        onRetry: _controller.retry,
        onLeave: () => unawaited(_controller.leave().then((_) => _close())),
      ),
      InterviewPhase.completed ||
      InterviewPhase.discarded => const SizedBox.shrink(),
      _ => _Turn(state: state, controller: _controller),
    };
  }
}

/// The current question and the candidate's answer.
class _Turn extends StatelessWidget {
  const _Turn({required this.state, required this.controller});

  final LiveInterviewState state;
  final LiveInterviewController controller;

  @override
  Widget build(BuildContext context) {
    final question = state.question;
    if (question == null) {
      return const _Working(title: 'Saving your answer', message: '');
    }
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: VoxoraBreakpoints.pageInsets(
          constraints.maxWidth,
          maxContentWidth: 760,
        ),
        // Fills a phone screen so the controls sit within thumb reach.
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - VoxoraSpacing.md * 2).clamp(
              0,
              640,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              QuestionCard(
                question: question,
                isSpeaking: state.phase == InterviewPhase.asking,
                hint: state.isHintVisible ? question.hint : null,
                onShowHint:
                    (state.progress?.configuration.allowHints ?? false) &&
                        question.hint.isNotEmpty &&
                        !state.isHintVisible
                    ? controller.showHint
                    : null,
                onRepeat: state.phase == InterviewPhase.reviewing
                    ? controller.repeatQuestion
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.only(top: VoxoraSpacing.lg),
                child: AnswerPanel(
                  key: ValueKey(question.id),
                  state: state,
                  controller: controller,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Working extends StatelessWidget {
  const _Working({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(VoxoraSpacing.xl),
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DotLoader(dot: 12),
              const SizedBox(height: VoxoraSpacing.xl),
              Text(
                title,
                textAlign: TextAlign.center,
                style: VoxoraTypography.headlineMedium,
              ),
              if (message.isNotEmpty) ...[
                const SizedBox(height: VoxoraSpacing.xs),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: VoxoraTypography.bodyMedium,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({
    required this.state,
    required this.onRetry,
    required this.onLeave,
  });

  final LiveInterviewState state;
  final VoidCallback onRetry;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final error = state.error;
    final saved = state.failedWhileFinishing
        ? '\nYour answers are saved, so you can score them later.'
        : '';
    return SingleChildScrollView(
      child: VoxoraEmptyState(
        icon: LucideIcons.circleAlert,
        title: state.failedWhileFinishing
            ? 'Your interview is not scored yet'
            : 'The interview is on hold',
        message: '${error?.message ?? 'Something went wrong.'}$saved',
        action: Column(
          children: [
            if (error?.canRetry ?? true) ...[
              VoxoraButton(
                label: 'Try again',
                icon: LucideIcons.refreshCw,
                onPressed: onRetry,
              ),
              const SizedBox(height: VoxoraSpacing.xs),
            ],
            VoxoraButton(
              label: 'Back to Overview',
              variant: VoxoraButtonVariant.ghost,
              onPressed: onLeave,
            ),
          ],
        ),
      ),
    );
  }
}

enum _ExitChoice { stay, finish, later, discard }

class _ExitDialog extends StatelessWidget {
  const _ExitDialog({required this.canResumeLater, required this.canScore});

  final bool canResumeLater;
  final bool canScore;

  @override
  Widget build(BuildContext context) {
    Widget option(
      String label,
      _ExitChoice choice, [
      VoxoraButtonVariant variant = VoxoraButtonVariant.secondary,
    ]) => Padding(
      padding: const EdgeInsets.only(top: VoxoraSpacing.xs),
      child: VoxoraButton(
        label: label,
        variant: variant,
        expand: true,
        onPressed: () => Navigator.of(context).pop(choice),
      ),
    );

    return AlertDialog(
      backgroundColor: VoxoraColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: VoxoraSpacing.borderRadiusMd,
        side: BorderSide(color: VoxoraColors.border),
      ),
      title: const Text(
        'Leave the interview?',
        style: VoxoraTypography.titleLarge,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            canResumeLater
                ? 'It is paused, and every answer you submitted is saved.'
                : 'It is paused. Demo interviews cannot be resumed later.',
            style: VoxoraTypography.bodyMedium,
          ),
          const SizedBox(height: VoxoraSpacing.xs),
          option('Keep going', _ExitChoice.stay, VoxoraButtonVariant.primary),
          if (canScore) option('Finish now', _ExitChoice.finish),
          if (canResumeLater) option('Continue later', _ExitChoice.later),
          option(
            'Discard interview',
            _ExitChoice.discard,
            VoxoraButtonVariant.ghost,
          ),
        ],
      ),
    );
  }
}
