import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/mock/mock_services.dart';
import '../../../core/services/interview_engine.dart';
import '../../../core/services/interview_models.dart';
import '../../../core/services/practice_repository.dart';
import '../../../core/services/voice_service.dart';
import '../../../core/utils/request_id.dart';

/// Marked and unmarked practice questions of the signed-in user.
final practiceHistoryProvider = FutureProvider<List<PracticeAttempt>>(
  (ref) => ref.watch(practiceRepositoryProvider).fetchAttempts(),
  retry: (retryCount, error) => null,
);

enum PracticePhase { choosing, loading, answering, listening, marking, marked }

class PracticeState {
  const PracticeState({
    this.phase = PracticePhase.choosing,
    this.attempt,
    this.heard = '',
    this.timeLeft,
    this.error,
  });

  static const Duration timeLimit = Duration(minutes: 2);

  final PracticePhase phase;
  final PracticeAttempt? attempt;

  /// Speech recognised so far for this answer.
  final String heard;

  /// Counts down in timed practice, otherwise `null`.
  final Duration? timeLeft;
  final String? error;

  bool get isBusy =>
      phase == PracticePhase.loading || phase == PracticePhase.marking;

  PracticeState copyWith({
    PracticePhase? phase,
    PracticeAttempt? attempt,
    String? heard,
    Duration? Function()? timeLeft,
    String? Function()? error,
  }) => PracticeState(
    phase: phase ?? this.phase,
    attempt: attempt ?? this.attempt,
    heard: heard ?? this.heard,
    timeLeft: timeLeft == null ? this.timeLeft : timeLeft(),
    error: error == null ? this.error : error(),
  );
}

final practiceProvider =
    NotifierProvider.autoDispose<PracticeController, PracticeState>(
      PracticeController.new,
    );

/// Asks one question at a time and has the answer marked.
class PracticeController extends Notifier<PracticeState> {
  late PracticeRepository _repository;
  late VoiceService _voice;
  Timer? _timer;

  /// Kept across a failed request, so retrying cannot create two questions.
  String? _pendingRequestId;

  @override
  PracticeState build() {
    _repository = ref.watch(practiceRepositoryProvider);
    _voice = ref.watch(voiceServiceProvider);
    _pendingRequestId = null;
    final subscriptions = [
      _voice.transcriptStream.listen((words) {
        if (state.phase == PracticePhase.listening) {
          state = state.copyWith(heard: words);
        }
      }),
      _voice.problemStream.listen((problem) {
        if (state.phase != PracticePhase.listening) return;
        state = state.copyWith(
          phase: PracticePhase.answering,
          error: () => switch (problem) {
            VoiceProblem.permissionDenied =>
              'Microphone access is off. You can type your answer.',
            VoiceProblem.unsupported =>
              'Speech recognition is not available here. Type your answer.',
            VoiceProblem.interrupted =>
              'Listening stopped. Try again or type your answer.',
          },
        );
      }),
    ];
    ref.onDispose(() {
      _timer?.cancel();
      for (final subscription in subscriptions) {
        unawaited(subscription.cancel());
      }
      unawaited(_voice.stop());
    });
    return const PracticeState();
  }

  Future<void> next({
    required String topic,
    required InterviewDifficulty difficulty,
    required bool isTimed,
  }) => _ask(
    isTimed: isTimed,
    request: (id) => _repository.nextQuestion(
      requestId: id,
      topic: topic,
      difficulty: difficulty,
    ),
  );

  Future<void> retry({required bool isTimed}) async {
    final id = state.attempt?.id;
    if (id == null) return;
    await _ask(
      isTimed: isTimed,
      request: (requestId) =>
          _repository.retry(requestId: requestId, attemptId: id),
    );
  }

  Future<void> _ask({
    required bool isTimed,
    required Future<PracticeAttempt> Function(String requestId) request,
  }) async {
    if (state.isBusy) return;
    final before = state.phase;
    state = state.copyWith(phase: PracticePhase.loading, error: () => null);
    try {
      final attempt = await request(_pendingRequestId ??= newRequestId());
      if (!ref.mounted) return;
      _pendingRequestId = null;
      state = PracticeState(
        phase: PracticePhase.answering,
        attempt: attempt,
        timeLeft: isTimed ? PracticeState.timeLimit : null,
      );
      if (isTimed) _startTimer();
    } on InterviewException catch (failure) {
      if (ref.mounted) {
        state = state.copyWith(phase: before, error: () => failure.message);
      }
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = state.timeLeft;
      if (left == null || left <= Duration.zero) {
        timer.cancel();
      } else {
        // At zero the answer can still be sent; the clock is a guide.
        state = state.copyWith(
          timeLeft: () => left - const Duration(seconds: 1),
        );
      }
    });
  }

  Future<void> startListening() async {
    if (state.phase != PracticePhase.answering) return;
    state = state.copyWith(
      phase: PracticePhase.listening,
      heard: '',
      error: () => null,
    );
    await _voice.startListening();
  }

  /// Stops recording and returns what was heard.
  Future<String> stopListening() async {
    if (state.phase != PracticePhase.listening) return state.heard;
    final heard = await _voice.stopListening();
    if (ref.mounted && state.phase == PracticePhase.listening) {
      state = state.copyWith(phase: PracticePhase.answering, heard: heard);
    }
    return heard;
  }

  Future<void> submit(String answer) async {
    final attempt = state.attempt;
    final text = answer.trim();
    if (attempt == null || state.phase != PracticePhase.answering) return;
    if (text.isEmpty) {
      state = state.copyWith(error: () => 'Say or type an answer first.');
      return;
    }
    state = state.copyWith(phase: PracticePhase.marking, error: () => null);
    try {
      final marked = await _repository.submit(
        attemptId: attempt.id,
        answer: text,
      );
      if (!ref.mounted) return;
      _timer?.cancel();
      state = PracticeState(phase: PracticePhase.marked, attempt: marked);
      ref.invalidate(practiceHistoryProvider);
    } on InterviewException catch (failure) {
      // The typed answer stays in the field, ready to send again.
      if (ref.mounted) {
        state = state.copyWith(
          phase: PracticePhase.answering,
          error: () => failure.message,
        );
      }
    }
  }

  void chooseTopic() {
    _timer?.cancel();
    _pendingRequestId = null;
    unawaited(_voice.stop());
    state = const PracticeState();
  }
}
