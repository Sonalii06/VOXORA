import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/services/interview_engine.dart';
import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/services/voice_service.dart';
import 'package:voxora/core/state/session_history_controller.dart';
import 'package:voxora/features/interview/application/live_interview_controller.dart';
import 'package:voxora/features/setup/application/session_setup_controller.dart';

import 'support/fake_voice.dart';

/// Demo engine with switchable failures and a call log.
class _Engine extends MockInterviewEngine {
  _Engine({super.history});

  final List<String> calls = [];
  final List<InterviewAnswer> received = [];
  SessionConfiguration? configuration;
  bool isFailing = false;

  void _log(String call) {
    calls.add(call);
    if (isFailing) throw const InterviewException('Offline', code: 'offline');
  }

  @override
  Future<InterviewProgress> start(
    SessionConfiguration configuration, {
    required String requestId,
  }) async {
    this.configuration = configuration;
    _log('start $requestId');
    return super.start(configuration, requestId: requestId);
  }

  @override
  Future<InterviewProgress> submitAnswer({
    required String sessionId,
    required String questionId,
    required InterviewAnswer answer,
  }) async {
    received.add(answer);
    _log('submit');
    return super.submitAnswer(
      sessionId: sessionId,
      questionId: questionId,
      answer: answer,
    );
  }

  @override
  Future<void> finish({
    required String sessionId,
    required Duration elapsed,
  }) async {
    _log('finish ${elapsed.inSeconds}');
    return super.finish(sessionId: sessionId, elapsed: elapsed);
  }

  @override
  Future<void> abandon(String sessionId) async {
    _log('abandon');
    return super.abandon(sessionId);
  }
}

class _Harness {
  _Harness(this.async, {bool pressure = false, bool hasVoice = true})
    : voice = FakeVoice(isAvailable: hasVoice) {
    engine = _Engine(history: history);
    container = ProviderContainer(
      overrides: [
        sessionHistoryRepositoryProvider.overrideWithValue(history),
        interviewEngineProvider.overrideWithValue(engine),
        voiceServiceProvider.overrideWithValue(voice),
      ],
    );
    container.read(sessionSetupProvider.notifier)
      ..selectQuestionCount(4)
      ..selectDuration(const Duration(minutes: 10))
      ..togglePressureMode(pressure);
    container.listen(liveInterviewProvider, (_, _) {});
  }

  final FakeAsync async;
  final FakeVoice voice;
  final MockSessionHistoryRepository history = MockSessionHistoryRepository(
    initialSessions: const [],
  );
  late final _Engine engine;
  late final ProviderContainer container;

  LiveInterviewState get state => container.read(liveInterviewProvider);
  InterviewPhase get phase => state.phase;

  void run(Future<void> Function(LiveInterviewController controller) action) {
    action(container.read(liveInterviewProvider.notifier));
    async.flushMicrotasks();
  }

  void begin() => run((c) => c.begin());

  void answer(String words) {
    voice.hear(words);
    run((c) => c.stopAnswering());
    run((c) => c.submit());
  }

  List<InterviewSessionRecord> get records =>
      container.read(sessionHistoryProvider);
}

void _test(
  String name,
  void Function(_Harness h) body, {
  bool pressure = false,
  bool hasVoice = true,
}) {
  test(name, () {
    fakeAsync((async) {
      final harness = _Harness(async, pressure: pressure, hasVoice: hasVoice);
      body(harness);
      harness.container.dispose();
      async.flushTimers();
    });
  });
}

void main() {
  _test('speaks, listens, submits, and stores the interview', (h) {
    h.begin();
    expect(h.voice.spoken, hasLength(1));
    expect(h.phase, InterviewPhase.listening);

    for (var i = 1; i <= 4; i++) {
      expect(h.state.question?.position, i);
      h.async.elapse(const Duration(seconds: 10));
      h.answer('Answer $i');
    }

    expect(h.phase, InterviewPhase.completed);
    expect(h.engine.received.map((a) => a.mode).toSet(), {AnswerMode.voice});
    expect(h.engine.received.first.duration, const Duration(seconds: 10));
    final record = h.records.single;
    expect(record.duration, const Duration(seconds: 40));
    expect(record.answers.map((a) => a.answer), [
      'Answer 1',
      'Answer 2',
      'Answer 3',
      'Answer 4',
    ]);
    // Nothing judged the answers, so nothing may claim a score.
    expect(record.overallScore, isNull);
    expect(record.status, SessionStatus.notScored);
  });

  _test('a failed submit keeps the answer and can be retried', (h) {
    h.begin();
    h.engine.isFailing = true;
    h.answer('Do not lose me');
    expect(h.phase, InterviewPhase.failed);
    expect(h.state.error?.message, 'Offline');

    h.engine.isFailing = false;
    h.run((c) => c.retry());
    expect(h.state.question?.position, 2);
    expect(h.state.error, isNull);
    expect(h.engine.received.last.text, 'Do not lose me');
  });

  _test('retrying a failed start reuses the same request id', (h) {
    h.engine.isFailing = true;
    h.begin();
    expect(h.phase, InterviewPhase.failed);
    h.engine.isFailing = false;
    h.run((c) => c.retry());
    expect(h.engine.calls, hasLength(2));
    expect(h.engine.calls.toSet(), hasLength(1));
    expect(h.phase, InterviewPhase.listening);
  });

  _test('a failed evaluation says the answers are saved', (h) {
    h.begin();
    h.answer('One');
    h.engine.isFailing = true;
    h.run((c) => c.finishNow());
    expect(h.phase, InterviewPhase.failed);
    expect(h.state.failedWhileFinishing, isTrue);

    h.engine.isFailing = false;
    h.run((c) => c.retry());
    expect(h.phase, InterviewPhase.completed);
    expect(h.records, hasLength(1));
  });

  _test('tapping submit twice sends one answer', (h) {
    h.begin();
    h.voice.hear('Once');
    h.run((c) => c.stopAnswering());
    h.run((c) async {
      await Future.wait([c.submit(), c.submit()]);
    });
    expect(h.engine.received, hasLength(1));
  });

  _test('falls back to typing without a microphone', (h) {
    h.begin();
    expect(h.phase, InterviewPhase.reviewing);
    expect(h.state.voiceProblem, VoiceProblem.unsupported);
    h.run((c) async => c.updateDraft('Typed'));
    h.run((c) => c.submit());
    expect(h.engine.received.single.mode, AnswerMode.text);
  }, hasVoice: false);

  _test('keeps what was heard when listening breaks, and can add more', (h) {
    h.begin();
    h.voice.hear('First part');
    h.voice.fail(VoiceProblem.interrupted);
    h.async.flushMicrotasks();
    expect(h.phase, InterviewPhase.reviewing);
    expect(h.state.draft, 'First part');

    h.run((c) => c.continueSpeaking());
    h.voice.hear('second part');
    h.run((c) => c.stopAnswering());
    expect(h.state.draft, 'First part second part');
  });

  _test('answering early cuts the question short', (h) {
    h.voice.holdSpeech = true;
    h.begin();
    expect(h.phase, InterviewPhase.asking);
    h.run((c) => c.skipSpeech());
    expect(h.phase, InterviewPhase.listening);
  });

  _test('pausing stops the microphone and the clock, then resumes', (h) {
    h.begin();
    h.voice.hear('Half an answer');
    h.run((c) => c.pause());
    expect(h.phase, InterviewPhase.paused);
    expect(h.voice.isListening, isFalse);
    h.async.elapse(const Duration(minutes: 5));
    expect(h.state.elapsed, Duration.zero);
    h.run((c) => c.resume());
    expect(h.phase, InterviewPhase.reviewing);
    expect(h.state.draft, 'Half an answer');
  });

  _test('pressure mode submits or skips when time runs out', (h) {
    h.begin();
    // Ten minutes over four questions.
    expect(h.state.questionTimeLeft, const Duration(seconds: 150));
    h.voice.hear('Rushed');
    h.async.elapse(const Duration(seconds: 151));
    expect(h.engine.received.single.text, 'Rushed');
    expect(h.state.question?.position, 2);

    h.async.elapse(const Duration(seconds: 151));
    expect(h.engine.received.last.mode, AnswerMode.skipped);
  }, pressure: true);

  _test('pausing does not hand out extra answer time', (h) {
    h.begin();
    h.async.elapse(const Duration(seconds: 30));
    h.run((c) => c.pause());
    h.run((c) => c.resume());
    expect(h.state.questionTimeLeft, const Duration(seconds: 120));
  }, pressure: true);

  _test('stops asking once the planned time is used up', (h) {
    h.begin();
    h.async.elapse(const Duration(minutes: 11));
    h.answer('Long answer');
    expect(h.phase, InterviewPhase.completed);
    expect(h.records.single.questionsAnswered, 1);
  });

  _test('skipping everything stores nothing', (h) {
    h.begin();
    for (var i = 0; i < 4; i++) {
      h.run((c) => c.skip());
    }
    expect(h.phase, InterviewPhase.discarded);
    expect(h.records, isEmpty);
  });

  _test('discarding tells the engine', (h) {
    h.begin();
    h.run((c) => c.discard());
    expect(h.engine.calls, contains('abandon'));
    expect(h.phase, InterviewPhase.discarded);
  });

  _test('sample resumes never shape an interview', (h) {
    h.begin();
    expect(h.engine.configuration?.useResumeContext, isTrue);
    expect(h.engine.configuration?.resumeId, isNull);
  });

  _test('an interrupted interview resumes at the open question', (h) {
    h.begin();
    h.async.elapse(const Duration(seconds: 20));
    h.answer('Saved answer');
    final sessionId = h.state.progress!.sessionId;
    h.container.invalidate(liveInterviewProvider);
    h.async.flushMicrotasks();

    h.run((c) => c.begin(sessionId: sessionId));
    expect(h.state.question?.position, 2);
    expect(h.state.elapsed, const Duration(seconds: 20));
  });
}
