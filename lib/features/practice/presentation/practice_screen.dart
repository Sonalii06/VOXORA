import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/layout/voxora_breakpoints.dart';
import '../../../core/mock/mock_services.dart';
import '../../../core/mock/sample_data.dart';
import '../../../core/services/interview_models.dart';
import '../../../core/services/practice_repository.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/dots/dot_meters.dart';
import '../../../core/widgets/dots/dot_wave.dart';
import '../../../core/widgets/voxora_back_button.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_choice_chip.dart';
import '../../../core/widgets/voxora_empty_state.dart';
import '../../../core/widgets/voxora_feedback.dart';
import '../../../core/widgets/voxora_notice.dart';
import '../../../core/widgets/voxora_page.dart';
import '../../../core/widgets/voxora_section_header.dart';
import '../../../core/widgets/voxora_switch_tile.dart';
import '../application/practice_controller.dart';
import '../../../core/state/consent_controller.dart';
import '../../../core/widgets/voxora_consent.dart';

/// One question at a time, marked straight away.
class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({super.key});

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  static final List<String> _topics = {
    ...VoxoraSampleData.vivaTopics,
    ...VoxoraSampleData.technicalTopics,
  }.toList(growable: false);

  final TextEditingController _answer = TextEditingController();
  String _topic = _topics.first;
  InterviewDifficulty _difficulty = InterviewDifficulty.intermediate;
  bool _isTimed = false;

  PracticeController get _controller => ref.read(practiceProvider.notifier);

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  void _next() {
    _answer.clear();
    _controller.next(topic: _topic, difficulty: _difficulty, isTimed: _isTimed);
  }

  Future<void> _record() async {
    if (ref.read(practiceProvider).phase == PracticePhase.listening) {
      final before = _answer.text.trim();
      final heard = await _controller.stopListening();
      if (!mounted || heard.isEmpty) return;
      _answer.text = before.isEmpty ? heard : '$before $heard';
    } else {
      FocusScope.of(context).unfocus();
      await _controller.startListening();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAvailable = ref.watch(practiceRepositoryProvider).isAvailable;
    final state = ref.watch(practiceProvider);
    return Scaffold(
      backgroundColor: VoxoraColors.background,
      appBar: AppBar(
        leading: const VoxoraBackButton(),
        title: const Text('Practice', style: VoxoraTypography.titleLarge),
      ),
      body: VoxoraPageBody(
        child: !isAvailable
            ? const VoxoraEmptyState(
                icon: LucideIcons.cloudOff,
                title: 'Practice needs an account',
                message:
                    'Questions and marking come from the VOXORA server, '
                    'which this build is not connected to.',
              )
            : LayoutBuilder(
                builder: (context, constraints) => ListView(
                  // Each step starts at its top, not at the last scroll offset.
                  key: ValueKey(switch (state.phase) {
                    PracticePhase.choosing => 'choose',
                    PracticePhase.loading => 'load',
                    PracticePhase.marked => 'result',
                    _ => 'question',
                  }),
                  padding: VoxoraBreakpoints.pageInsets(
                    constraints.maxWidth,
                    maxContentWidth: 720,
                  ),
                  children: [
                    if (state.error case final error?) ...[
                      VoxoraNotice(message: error, isError: true),
                      const SizedBox(height: VoxoraSpacing.md),
                    ],
                    ...switch (state.phase) {
                      PracticePhase.choosing => _chooser(
                        hasConsent: ref.watch(consentProvider).value ?? false,
                      ),
                      PracticePhase.loading => const [
                        SizedBox(height: 120),
                        Center(child: DotLoader(dot: 12)),
                        SizedBox(height: VoxoraSpacing.lg),
                        Text(
                          'Writing a question',
                          textAlign: TextAlign.center,
                          style: VoxoraTypography.titleMedium,
                        ),
                      ],
                      PracticePhase.marked => _result(state.attempt!),
                      _ => _question(state),
                    },
                  ],
                ),
              ),
      ),
    );
  }

  List<Widget> _chooser({required bool hasConsent}) => [
    const VoxoraPageTitle(
      title: 'One question at a time',
      subtitle: 'Answer it, see your mark, then try the next.',
    ),
    const SizedBox(height: VoxoraSpacing.xl),
    const VoxoraSectionHeader(title: 'Topic'),
    const SizedBox(height: VoxoraSpacing.sm),
    Wrap(
      spacing: VoxoraSpacing.xs,
      runSpacing: VoxoraSpacing.xs,
      children: [
        for (final topic in _topics)
          VoxoraChoiceChip(
            label: topic,
            selected: topic == _topic,
            onTap: () => setState(() => _topic = topic),
          ),
      ],
    ),
    const SizedBox(height: VoxoraSpacing.xl),
    const VoxoraSectionHeader(title: 'Difficulty'),
    const SizedBox(height: VoxoraSpacing.sm),
    Wrap(
      spacing: VoxoraSpacing.xs,
      runSpacing: VoxoraSpacing.xs,
      children: [
        for (final difficulty in InterviewDifficulty.values)
          VoxoraChoiceChip(
            label: difficulty.label,
            selected: difficulty == _difficulty,
            onTap: () => setState(() => _difficulty = difficulty),
          ),
      ],
    ),
    const SizedBox(height: VoxoraSpacing.md),
    VoxoraSwitchTile(
      icon: LucideIcons.timer,
      title: 'Timed',
      subtitle: 'Show a two-minute countdown',
      value: _isTimed,
      onChanged: (value) => setState(() => _isTimed = value),
    ),
    const SizedBox(height: VoxoraSpacing.lg),
    if (!hasConsent) ...[
      VoxoraConsentTile(
        text:
            'I agree that my microphone is used while I answer, and that my '
            'answers are sent to Google Gemini to be marked.',
        value: false,
        onChanged: (_) => ref.read(consentProvider.notifier).agree(),
      ),
      const SizedBox(height: VoxoraSpacing.md),
    ],
    VoxoraButton(
      label: 'Ask me a question',
      expand: true,
      onPressed: hasConsent ? _next : null,
    ),
    const SizedBox(height: VoxoraSpacing.xxl),
    const _Progress(),
  ];

  List<Widget> _question(PracticeState state) {
    final attempt = state.attempt!;
    final isListening = state.phase == PracticePhase.listening;
    final isMarking = state.phase == PracticePhase.marking;
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              '${attempt.topic} · ${attempt.difficulty.label}',
              style: VoxoraTypography.bodySmall,
            ),
          ),
          if (state.timeLeft case final left?)
            Text(
              VoxoraFormatters.timer(left),
              style: VoxoraTypography.monoDisplay.copyWith(
                fontSize: 26,
                color: left.inSeconds <= 15 ? VoxoraColors.primary : null,
              ),
            ),
        ],
      ),
      const SizedBox(height: VoxoraSpacing.sm),
      SelectableText(attempt.question, style: VoxoraTypography.headlineMedium),
      const SizedBox(height: VoxoraSpacing.lg),
      if (isListening) ...[
        const DotWaveReveal(height: 96, color: VoxoraColors.textPrimary),
        const SizedBox(height: VoxoraSpacing.xs),
        Text(
          state.heard.isEmpty ? 'Listening' : state.heard,
          style: VoxoraTypography.bodyMedium,
        ),
      ] else
        TextField(
          key: const ValueKey('practice-answer'),
          controller: _answer,
          enabled: !isMarking,
          minLines: 4,
          maxLines: 10,
          maxLength: 8000,
          style: VoxoraTypography.bodyLarge,
          decoration: const InputDecoration(
            hintText: 'Type your answer, or use the microphone',
            counterText: '',
          ),
        ),
      const SizedBox(height: VoxoraSpacing.md),
      VoxoraButton(
        label: isListening ? 'Stop recording' : 'Answer by voice',
        icon: isListening ? LucideIcons.square : LucideIcons.mic,
        variant: VoxoraButtonVariant.secondary,
        expand: true,
        onPressed: isMarking ? null : _record,
      ),
      const SizedBox(height: VoxoraSpacing.xs),
      VoxoraButton(
        label: isMarking ? 'Marking…' : 'Mark my answer',
        expand: true,
        onPressed: isListening || isMarking
            ? null
            : () => _controller.submit(_answer.text),
      ),
      const SizedBox(height: VoxoraSpacing.xs),
      VoxoraButton(
        label: 'Choose another topic',
        variant: VoxoraButtonVariant.ghost,
        expand: true,
        onPressed: isMarking
            ? null
            : () {
                _answer.clear();
                _controller.chooseTopic();
              },
      ),
    ];
  }

  List<Widget> _result(PracticeAttempt attempt) => [
    FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        VoxoraFormatters.percent(attempt.score!),
        style: VoxoraTypography.monoDisplay.copyWith(fontSize: 72),
      ),
    ),
    Text(
      attempt.isCorrect ? 'Correct enough to pass' : 'Not there yet',
      style: VoxoraTypography.titleMedium,
    ),
    const SizedBox(height: VoxoraSpacing.sm),
    DotMeter(value: attempt.score! / 100),
    const SizedBox(height: VoxoraSpacing.xl),
    Text(attempt.question, style: VoxoraTypography.titleLarge),
    _Part('You said', attempt.answer),
    _Part('Feedback', attempt.feedback),
    if (attempt.missingConcepts.isNotEmpty)
      _Part('What was missing', attempt.missingConcepts.join('\n')),
    if (attempt.strongerAnswer.isNotEmpty)
      _Part('A stronger answer', attempt.strongerAnswer),
    const SizedBox(height: VoxoraSpacing.xl),
    VoxoraButton(label: 'Next question', expand: true, onPressed: _next),
    const SizedBox(height: VoxoraSpacing.xs),
    VoxoraButton(
      label: 'Try this one again',
      icon: LucideIcons.rotateCcw,
      variant: VoxoraButtonVariant.secondary,
      expand: true,
      onPressed: () {
        _answer.clear();
        _controller.retry(isTimed: _isTimed);
      },
    ),
    const SizedBox(height: VoxoraSpacing.xs),
    VoxoraButton(
      label: 'Topics and progress',
      variant: VoxoraButtonVariant.ghost,
      expand: true,
      onPressed: _controller.chooseTopic,
    ),
  ];
}

class _Part extends StatelessWidget {
  const _Part(this.label, this.text);

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: VoxoraSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: VoxoraTypography.labelMedium),
        const SizedBox(height: VoxoraSpacing.xxs),
        SelectableText(
          text,
          style: VoxoraTypography.bodyLarge.copyWith(height: 1.55),
        ),
      ],
    ),
  );
}

/// Mastery per topic and the latest questions.
class _Progress extends ConsumerWidget {
  const _Progress();

  static const int _recentCount = 10;

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showVoxoraConfirmDialog(
      context,
      title: 'Clear practice history?',
      message: 'Your practice questions and marks are deleted for good.',
      confirmLabel: 'Clear',
    );
    if (!confirmed) return;
    try {
      await ref.read(practiceRepositoryProvider).clearHistory();
      ref.invalidate(practiceHistoryProvider);
    } catch (_) {
      if (context.mounted) {
        showVoxoraMessage(context, 'Your history could not be cleared.');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(practiceHistoryProvider)
        .when(
          loading: () => const Center(child: DotLoader()),
          error: (_, _) => VoxoraButton(
            label: 'Could not load your progress. Retry',
            variant: VoxoraButtonVariant.secondary,
            onPressed: () => ref.invalidate(practiceHistoryProvider),
          ),
          data: (attempts) {
            final marked = attempts.where((a) => a.isMarked).toList();
            if (marked.isEmpty) {
              return const Text(
                'Your progress on each topic appears here after your first '
                'answer.',
                style: VoxoraTypography.bodyMedium,
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VoxoraSectionHeader(
                  title: 'Your progress',
                  subtitle: 'Average of your last answers on each topic',
                  trailing: TextButton(
                    onPressed: () => _clear(context, ref),
                    child: const Text('Clear'),
                  ),
                ),
                for (final topic in TopicMastery.from(marked)) ...[
                  const SizedBox(height: VoxoraSpacing.md),
                  Text(topic.topic, style: VoxoraTypography.titleMedium),
                  Wrap(
                    spacing: VoxoraSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        VoxoraFormatters.percent(topic.average),
                        style: VoxoraTypography.monoDisplay.copyWith(
                          fontSize: 22,
                        ),
                      ),
                      Text(
                        '${topic.correct}/${topic.answered} correct',
                        style: VoxoraTypography.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: VoxoraSpacing.xs),
                  DotMeter(value: topic.average / 100),
                ],
                const SizedBox(height: VoxoraSpacing.xl),
                const VoxoraSectionHeader(title: 'Recent questions'),
                for (final attempt in marked.take(_recentCount))
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(
                      bottom: VoxoraSpacing.md,
                    ),
                    title: Text(
                      attempt.question,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: VoxoraTypography.bodyMedium.copyWith(
                        color: VoxoraColors.textPrimary,
                      ),
                    ),
                    leading: SizedBox(
                      width: 52,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          VoxoraFormatters.percent(attempt.score!),
                          style: VoxoraTypography.monoDisplay.copyWith(
                            fontSize: 22,
                            color: attempt.isCorrect
                                ? VoxoraColors.textPrimary
                                : VoxoraColors.primary,
                          ),
                        ),
                      ),
                    ),
                    children: [
                      _Part('You said', attempt.answer),
                      _Part('Feedback', attempt.feedback),
                      if (attempt.strongerAnswer.isNotEmpty)
                        _Part('A stronger answer', attempt.strongerAnswer),
                    ],
                  ),
              ],
            );
          },
        );
  }
}
