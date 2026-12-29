import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/app/config/app_constants.dart';
import 'package:voxora/app/router/app_router.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/services/interview_engine.dart';
import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/widgets/voxora_telemetry_tile.dart';
import 'package:voxora/features/setup/application/session_setup_controller.dart';

import 'support/fake_voice.dart';
import 'support/session_factory.dart';

/// Stands in for the server: it scores what was answered.
class _ScoringEngine extends MockInterviewEngine {
  _ScoringEngine(this.records);

  final MockSessionHistoryRepository records;
  bool evaluationFails = false;
  InterviewProgress? _last;

  @override
  bool get isDemo => false;

  @override
  Future<InterviewProgress> submitAnswer({
    required String sessionId,
    required String questionId,
    required InterviewAnswer answer,
  }) async => _last = await super.submitAnswer(
    sessionId: sessionId,
    questionId: questionId,
    answer: answer,
  );

  InterviewSessionRecord _record(String id, {required bool scored}) =>
      InterviewSessionRecord(
        id: id,
        mode: InterviewMode.viva,
        topic: 'Operating Systems',
        difficulty: InterviewDifficulty.intermediate,
        completedAt: DateTime(2026, 12, 24),
        duration: const Duration(minutes: 2),
        overallScore: scored ? 58 : null,
        stage: scored
            ? SessionStage.evaluated
            : SessionStage.awaitingEvaluation,
        questionsAnswered: 4,
        totalQuestions: 4,
        summary: '',
        strengths: const [],
        improvements: const [],
        rubric: scored ? [criterion('Technical correctness', 58)] : const [],
        transcript: const [],
        answers: [
          for (final question in _last!.questions)
            AnswerReview(
              question: question.text,
              answer: _last!.answers[question.id]?.text,
              score: scored ? 58 : null,
              feedback: scored ? 'Give an example.' : '',
            ),
        ],
      );

  @override
  Future<void> finish({
    required String sessionId,
    required Duration elapsed,
  }) async {
    await records.saveSession(_record(sessionId, scored: !evaluationFails));
    if (evaluationFails) throw const InterviewException('AI is busy.');
  }
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(overrides: overrides, child: const VoxoraApp()),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(VoxoraApp)));
}

/// The listening animation never settles, so pump a fixed time instead.
Future<void> _step(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Agrees to the microphone and AI notice, then starts.
Future<void> _agreeAndStart(WidgetTester tester) async {
  final agreement = find.textContaining('I agree that my microphone');
  if (agreement.evaluate().isNotEmpty) {
    await tester.ensureVisible(agreement);
    await _step(tester);
    await tester.tap(agreement);
    await _step(tester);
    expect(agreement, findsNothing);
  }
  await _tap(tester, 'Start interview');
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await _step(tester);
  await tester.tap(find.text(label));
  await _step(tester);
}

Future<void> _answerAll(WidgetTester tester, FakeVoice voice) async {
  for (var i = 1; i <= 4; i++) {
    expect(find.text('Question $i of 4'), findsOneWidget);
    expect(find.text('Listening'), findsOneWidget);
    voice.hear('Spoken answer $i');
    await _tap(tester, 'Done speaking');
    await _tap(tester, 'Submit answer');
  }
}

void main() {
  late FakeVoice voice;
  late MockSessionHistoryRepository records;
  late _ScoringEngine engine;
  late List<Override> online;

  setUp(() {
    voice = FakeVoice();
    records = MockSessionHistoryRepository(initialSessions: const []);
    engine = _ScoringEngine(records);
    online = [
      voiceServiceProvider.overrideWithValue(voice),
      sessionHistoryRepositoryProvider.overrideWithValue(records),
      interviewEngineProvider.overrideWithValue(engine),
    ];
  });

  Future<ProviderContainer> start(WidgetTester tester) async {
    final container = await _pump(tester, overrides: online);
    container.read(sessionSetupProvider.notifier).selectQuestionCount(4);
    container.read(appRouterProvider).go(AppRoutes.setup);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Continue to briefing'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _tap(tester, 'Continue to briefing');

    await _tap(tester, 'Test');
    voice.hear('testing one two');
    await _tap(tester, 'Stop');
    expect(find.text('Heard: “testing one two”'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Start interview'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await _agreeAndStart(tester);
    return container;
  }

  testWidgets('setup to spoken answers to feedback, history, and analytics', (
    tester,
  ) async {
    final container = await start(tester);
    await _answerAll(tester, voice);
    await tester.pumpAndSettle();

    expect(find.text('Feedback report'), findsOneWidget);
    expect(find.text('58%'), findsWidgets);
    expect(voice.isListening, isFalse);
    await tester.scrollUntilVisible(
      find.text('Spoken answer 2'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);

    final router = container.read(appRouterProvider)..go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(VoxoraTelemetryTile, '58%'), findsOneWidget);
    router.go(AppRoutes.history);
    await tester.pumpAndSettle();
    expect(find.text('1 session'), findsOneWidget);
    router.go(AppRoutes.performance);
    await tester.pumpAndSettle();
    expect(find.text('Based on 1 scored session'), findsOneWidget);
  });

  testWidgets('an unscored interview is saved and can be scored later', (
    tester,
  ) async {
    engine.evaluationFails = true;
    final container = await start(tester);
    await _answerAll(tester, voice);
    expect(find.text('Your interview is not scored yet'), findsOneWidget);
    await _tap(tester, 'Back to Overview');
    await tester.pumpAndSettle();

    container.read(appRouterProvider).go(AppRoutes.performance);
    await tester.pumpAndSettle();
    expect(find.text('No scores to analyse yet'), findsOneWidget);

    container.read(appRouterProvider).go(AppRoutes.history);
    await tester.pumpAndSettle();
    expect(find.text('Not scored'), findsOneWidget);
    await tester.tap(find.text('Operating Systems'));
    await tester.pumpAndSettle();

    engine.evaluationFails = false;
    await _tap(tester, 'Score this interview');
    await tester.pumpAndSettle();
    expect(find.text('58%'), findsWidgets);
  });

  testWidgets('leaving pauses first and can be cancelled', (tester) async {
    await start(tester);
    voice.hear('Unsent words');
    await tester.tap(find.byTooltip('Leave interview'));
    await _step(tester);
    expect(find.text('Leave the interview?'), findsOneWidget);
    expect(voice.isListening, isFalse);

    await _tap(tester, 'Keep going');
    expect(find.text('Unsent words'), findsOneWidget);
  });

  testWidgets('going to the background stops the microphone', (tester) async {
    await start(tester);
    expect(voice.isListening, isTrue);
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await _step(tester);
    expect(voice.isListening, isFalse);
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await _step(tester);
    expect(find.text('Resume interview'), findsOneWidget);
  });

  testWidgets('deleting an interview removes it everywhere', (tester) async {
    await records.saveSession(buildSession(id: 'gone', score: 70));
    await records.saveSession(buildSession(id: 'kept', score: 90));
    final container = await _pump(tester, overrides: online);
    container.read(appRouterProvider).push(AppRoutes.feedbackFor('gone'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete interview'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('1 session'), findsOneWidget);
    container.read(appRouterProvider).go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(VoxoraTelemetryTile, '90%'), findsOneWidget);
  });

  testWidgets('demo mode says so and never shows a score', (tester) async {
    final container = await _pump(tester);
    container.read(sessionSetupProvider.notifier).selectQuestionCount(4);
    container.read(appRouterProvider).push(AppRoutes.briefing);
    await tester.pumpAndSettle();
    expect(find.textContaining('not scored'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Start interview'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await _agreeAndStart(tester);
    await tester.enterText(
      find.byKey(const ValueKey('interview-answer')),
      'Typed answer',
    );
    await _step(tester);
    await _tap(tester, 'Submit answer');
    await tester.tap(find.byTooltip('Leave interview'));
    await _step(tester);
    await _tap(tester, 'Finish now');
    await tester.pumpAndSettle();

    expect(find.textContaining('cannot judge answers'), findsOneWidget);
    expect(find.text('Typed answer'), findsOneWidget);
  });
}
