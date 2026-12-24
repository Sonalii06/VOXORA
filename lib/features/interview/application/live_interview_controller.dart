import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/mock/mock_services.dart';
import '../../../core/services/interview_engine.dart';
import '../../../core/services/interview_models.dart';
import '../../../core/services/voice_service.dart';
import '../../../core/state/session_history_controller.dart';
import '../../../core/utils/request_id.dart';
import '../../setup/application/session_setup_controller.dart';

/// Lifecycle of a live interview.
enum InterviewPhase {
  /// Loading the first or resumed question.
  preparing,

  /// The interviewer is speaking.
  asking,

  /// The microphone is capturing an answer.
  listening,

  /// The answer can be checked, edited, typed, or re-recorded.
  reviewing,

  /// The answer is being saved and the next question generated.
  submitting,
  paused,

  /// The interview is over and being evaluated.
  finishing,
  completed,

  /// Ended without anything to evaluate.
  discarded,
  failed,
}

/// Immutable view of a live interview.
class LiveInterviewState {
  const LiveInterviewState({
    this.phase = InterviewPhase.preparing,
    this.progress,
    this.draft = '',
    this.elapsed = Duration.zero,
    this.questionTimeLeft,
    this.voiceProblem,
    this.isHintVisible = false,
    this.error,
    this.failedWhileFinishing = false,
  });

  final InterviewPhase phase;
  final InterviewProgress? progress;

  /// The answer as heard or typed so far.
  final String draft;
  final Duration elapsed;

  /// Remaining time for this answer in pressure mode, otherwise `null`.
  final Duration? questionTimeLeft;

  /// Why answers have to be typed, if they do.
  final VoiceProblem? voiceProblem;
  final bool isHintVisible;
  final InterviewException? error;

  /// Whether every answer is saved and only the evaluation failed.
  final bool failedWhileFinishing;

  InterviewQuestion? get question => progress?.currentQuestion;

  bool get hasAnswers =>
      progress?.answers.values.any((a) => a.mode != AnswerMode.skipped) ??
      false;

  /// Phases in which the candidate is taking their turn.
  bool get isActive => switch (phase) {
    InterviewPhase.asking ||
    InterviewPhase.listening ||
    InterviewPhase.reviewing => true,
    _ => false,
  };

  bool get isOver => switch (phase) {
    InterviewPhase.completed || InterviewPhase.discarded => true,
    _ => false,
  };

  LiveInterviewState copyWith({
    InterviewPhase? phase,
    InterviewProgress? progress,
    String? draft,
    Duration? elapsed,
    Duration? Function()? questionTimeLeft,
    VoiceProblem? Function()? voiceProblem,
    bool? isHintVisible,
    InterviewException? Function()? error,
    bool? failedWhileFinishing,
  }) {
    return LiveInterviewState(
      phase: phase ?? this.phase,
      progress: progress ?? this.progress,
      draft: draft ?? this.draft,
      elapsed: elapsed ?? this.elapsed,
      questionTimeLeft: questionTimeLeft == null
          ? this.questionTimeLeft
          : questionTimeLeft(),
      voiceProblem: voiceProblem == null ? this.voiceProblem : voiceProblem(),
      isHintVisible: isHintVisible ?? this.isHintVisible,
      error: error == null ? this.error : error(),
      failedWhileFinishing: failedWhileFinishing ?? this.failedWhileFinishing,
    );
  }
}

final liveInterviewProvider =
    NotifierProvider.autoDispose<LiveInterviewController, LiveInterviewState>(
      LiveInterviewController.new,
    );

/// State machine for one live interview.
///
/// Every answer is stored by the engine before the next question is produced,
/// so any failure can be retried and an interrupted interview resumed.
class LiveInterviewController extends Notifier<LiveInterviewState> {
  static const Duration _tick = Duration(seconds: 1);
  static const Duration _minAnswerTime = Duration(seconds: 45);
  static const Duration _maxAnswerTime = Duration(minutes: 3);

  late InterviewEngine _engine;
  late VoiceService _voice;
  Timer? _timer;
  Future<void> Function()? _retry;
  bool _started = false;

  /// Invalidates speech and recording steps that a later action replaced.
  int _turn = 0;
  String _heardBefore = '';
  bool _usedVoice = false;
  Duration _questionStartedAt = Duration.zero;

  @override
  LiveInterviewState build() {
    _engine = ref.watch(interviewEngineProvider);
    _voice = ref.watch(voiceServiceProvider);
    // The same controller object may be built again after an invalidation.
    _started = false;
    _retry = null;
    _turn++;
    final words = _voice.transcriptStream.listen(_onWords);
    final problems = _voice.problemStream.listen(_onVoiceProblem);
    ref.onDispose(() {
      _timer?.cancel();
      unawaited(words.cancel());
      unawaited(problems.cancel());
      unawaited(_voice.stop());
    });
    return const LiveInterviewState();
  }

  /// Starts a new interview, or resumes [sessionId]. Later calls do nothing.
  Future<void> begin({String? sessionId}) async {
    if (_started) return;
    _started = true;
    final requestId = newRequestId();
    _timer = Timer.periodic(_tick, (_) => _onTick());
    await _attempt(() async {
      state = state.copyWith(phase: InterviewPhase.preparing);
      final progress = sessionId != null
          ? await _engine.resume(sessionId)
          : await _engine.start(await _configuration(), requestId: requestId);
      if (!ref.mounted) return;
      state = state.copyWith(elapsed: progress.answeredDuration);
      await _advance(progress);
    });
  }

  Future<SessionConfiguration> _configuration() async {
    final setup = ref.read(sessionSetupProvider);
    try {
      final resume = setup.useResumeContext
          ? await ref.read(resumeRepositoryProvider).fetchActiveResume()
          : null;
      final repository = setup.mode == InterviewMode.projectDefence
          ? await ref.read(repositoryAnalysisRepositoryProvider).fetchLatest()
          : null;
      return setup.copyWith(
        // Sample content must never shape an interview.
        resumeId: resume == null || resume.profile.isSample
            ? null
            : resume.profile.id,
        repositoryId: repository?.id,
      );
    } on InterviewException {
      rethrow;
    } catch (_) {
      throw const InterviewException(
        'Could not load your resume or repository. Try again.',
      );
    }
  }

  /// Runs [step], turning a failure into a state the user can retry from.
  Future<void> _attempt(
    Future<void> Function() step, {
    bool isFinishing = false,
  }) async {
    if (state.error != null) state = state.copyWith(error: () => null);
    try {
      await step();
    } on InterviewException catch (error) {
      if (!ref.mounted) return;
      _retry = () => _attempt(step, isFinishing: isFinishing);
      state = state.copyWith(
        phase: InterviewPhase.failed,
        error: () => error,
        failedWhileFinishing: isFinishing,
      );
    }
  }

  Future<void> retry() async {
    if (state.phase != InterviewPhase.failed) return;
    await _retry?.call();
  }

  bool get _isTimeUp {
    final target = state.progress?.configuration.targetDuration;
    return target != null && state.hasAnswers && state.elapsed >= target;
  }

  Future<void> _advance(InterviewProgress progress) async {
    state = state.copyWith(progress: progress);
    if (progress.currentQuestion == null || _isTimeUp) {
      await _finish();
    } else {
      // Not awaited: speaking and listening outlive the step being attempted.
      unawaited(_ask());
    }
  }

  Duration? get _answerTime {
    final configuration = state.progress?.configuration;
    if (configuration == null || !configuration.pressureMode) return null;
    final share = configuration.targetDuration ~/ configuration.targetQuestions;
    if (share < _minAnswerTime) return _minAnswerTime;
    return share > _maxAnswerTime ? _maxAnswerTime : share;
  }

  Future<void> _ask() async {
    final question = state.question;
    if (question == null) return;
    final turn = ++_turn;
    _heardBefore = '';
    _usedVoice = false;
    _questionStartedAt = state.elapsed;
    state = state.copyWith(
      phase: InterviewPhase.asking,
      draft: '',
      isHintVisible: false,
      questionTimeLeft: () => _answerTime,
    );
    await _voice.speakPrompt(question.text);
    if (!_isCurrent(turn, InterviewPhase.asking)) return;
    await _listen(turn);
  }

  bool _isCurrent(int turn, InterviewPhase phase) =>
      ref.mounted && turn == _turn && state.phase == phase;

  Future<void> _listen(int turn) async {
    final available = await _voice.checkAvailability();
    if (!ref.mounted || turn != _turn) return;
    if (!available) {
      state = state.copyWith(
        phase: InterviewPhase.reviewing,
        voiceProblem: () => _voice.lastProblem ?? VoiceProblem.unsupported,
      );
      return;
    }
    _usedVoice = true;
    state = state.copyWith(
      phase: InterviewPhase.listening,
      voiceProblem: () => null,
    );
    await _voice.startListening();
  }

  String _withEarlierWords(String words) =>
      [_heardBefore, words.trim()].where((part) => part.isNotEmpty).join(' ');

  void _onWords(String words) {
    if (state.phase != InterviewPhase.listening) return;
    state = state.copyWith(draft: _withEarlierWords(words));
  }

  void _onVoiceProblem(VoiceProblem problem) {
    if (state.phase != InterviewPhase.listening) return;
    _turn++;
    state = state.copyWith(
      phase: InterviewPhase.reviewing,
      voiceProblem: () => problem,
    );
  }

  void _onTick() {
    if (!state.isActive) return;
    state = state.copyWith(elapsed: state.elapsed + _tick);
    final left = state.questionTimeLeft;
    if (left == null || state.phase == InterviewPhase.asking) return;
    final next = left - _tick;
    state = state.copyWith(
      questionTimeLeft: () => next.isNegative ? Duration.zero : next,
    );
    if (next <= Duration.zero) unawaited(_onAnswerTimeUp());
  }

  Future<void> _onAnswerTimeUp() async {
    await _capture();
    if (!ref.mounted || state.phase != InterviewPhase.reviewing) return;
    await (state.draft.trim().isEmpty ? skip() : submit());
  }

  /// Ends recording, keeping what was heard.
  Future<void> _capture() async {
    if (state.phase != InterviewPhase.listening) return;
    final turn = ++_turn;
    state = state.copyWith(phase: InterviewPhase.reviewing);
    final heard = _withEarlierWords(await _voice.stopListening());
    if (ref.mounted && turn == _turn && heard.length > state.draft.length) {
      state = state.copyWith(draft: heard);
    }
  }

  /// Cuts the spoken question short; listening then starts immediately.
  Future<void> skipSpeech() async {
    if (state.phase == InterviewPhase.asking) await _voice.stop();
  }

  Future<void> repeatQuestion() async {
    if (state.phase != InterviewPhase.reviewing) return;
    final question = state.question;
    if (question != null) await _voice.speakPrompt(question.text);
  }

  Future<void> stopAnswering() => _capture();

  /// Records more, adding to the current answer.
  Future<void> continueSpeaking() async {
    if (state.phase != InterviewPhase.reviewing) return;
    _heardBefore = state.draft.trim();
    await _listen(++_turn);
  }

  Future<void> typeInstead() async {
    if (state.phase == InterviewPhase.asking) {
      _turn++;
      state = state.copyWith(phase: InterviewPhase.reviewing);
      await _voice.stop();
    } else {
      await _capture();
    }
  }

  void updateDraft(String text) {
    if (state.phase != InterviewPhase.reviewing || text == state.draft) return;
    state = state.copyWith(draft: text);
  }

  void showHint() => state = state.copyWith(isHintVisible: true);

  Future<void> submit() async {
    if (state.phase != InterviewPhase.reviewing) return;
    final text = state.draft.trim();
    if (text.isEmpty) return;
    await _send(
      InterviewAnswer(
        text: text,
        mode: _usedVoice ? AnswerMode.voice : AnswerMode.text,
        duration: state.elapsed - _questionStartedAt,
      ),
    );
  }

  Future<void> skip() async {
    if (!state.isActive) return;
    await _send(
      InterviewAnswer.skipped(duration: state.elapsed - _questionStartedAt),
    );
  }

  Future<void> _send(InterviewAnswer answer) async {
    final progress = state.progress;
    final question = state.question;
    if (progress == null || question == null) return;
    _turn++;
    // Set before any await, so a second tap cannot send twice.
    state = state.copyWith(phase: InterviewPhase.submitting);
    await _voice.stop();
    await _attempt(() async {
      state = state.copyWith(phase: InterviewPhase.submitting);
      final next = await _engine.submitAnswer(
        sessionId: progress.sessionId,
        questionId: question.id,
        answer: answer,
      );
      if (ref.mounted) await _advance(next);
    });
  }

  /// Stops audio and the clock, for example when the app goes to background.
  Future<void> pause() async {
    if (!state.isActive) return;
    await _capture();
    if (!ref.mounted || !state.isActive) return;
    _turn++;
    state = state.copyWith(phase: InterviewPhase.paused);
    await _voice.stop();
  }

  Future<void> resume() async {
    if (state.phase != InterviewPhase.paused) return;
    if (state.draft.trim().isEmpty) {
      final timeLeft = state.questionTimeLeft;
      final asked = _ask();
      // Pausing must not hand out extra answer time.
      state = state.copyWith(questionTimeLeft: () => timeLeft);
      await asked;
    } else {
      state = state.copyWith(phase: InterviewPhase.reviewing);
    }
  }

  /// Ends early, evaluating the answers given so far.
  Future<void> finishNow() async {
    if (state.isOver || state.phase == InterviewPhase.finishing) return;
    if (!state.hasAnswers) return discard();
    _turn++;
    await _finish();
  }

  Future<void> _finish() async {
    final progress = state.progress;
    if (progress == null) return;
    await _voice.stop();
    if (!ref.mounted) return;
    await _attempt(() async {
      state = state.copyWith(phase: InterviewPhase.finishing);
      try {
        await _engine.finish(
          sessionId: progress.sessionId,
          elapsed: state.elapsed,
        );
      } finally {
        // Shown in History even when the evaluation still has to be retried.
        if (ref.mounted) await _refreshHistory();
      }
      if (!ref.mounted) return;
      final isStored = ref
          .read(sessionHistoryProvider)
          .any((session) => session.id == progress.sessionId);
      state = state.copyWith(
        phase: isStored || state.hasAnswers
            ? InterviewPhase.completed
            : InterviewPhase.discarded,
      );
    }, isFinishing: true);
  }

  Future<void> discard() async {
    final progress = state.progress;
    if (state.isOver) return;
    _turn++;
    state = state.copyWith(phase: InterviewPhase.discarded);
    await _voice.stop();
    if (progress == null) return;
    try {
      await _engine.abandon(progress.sessionId);
    } on InterviewException {
      // It stays in History as unfinished, where it can be deleted.
    }
    if (ref.mounted) await _refreshHistory();
  }

  /// Makes a paused or interrupted interview show up in History.
  Future<void> leave() async {
    await pause();
    if (ref.mounted) await _refreshHistory();
  }

  Future<void> _refreshHistory() async {
    try {
      await ref.read(sessionRecordsProvider.notifier).refresh();
    } catch (_) {
      // History offers its own retry when it is opened.
      if (ref.mounted) ref.invalidate(sessionRecordsProvider);
    }
  }
}
