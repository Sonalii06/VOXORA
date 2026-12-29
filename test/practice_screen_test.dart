import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/app/config/app_constants.dart';
import 'package:voxora/app/router/app_router.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/services/practice_repository.dart';
import 'package:voxora/core/services/voice_service.dart';

import 'support/fake_practice.dart';
import 'support/fake_voice.dart';

Future<void> _open(
  WidgetTester tester,
  FakePractice practice, {
  FakeVoice? voice,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        practiceRepositoryProvider.overrideWithValue(practice),
        voiceServiceProvider.overrideWithValue(voice ?? FakeVoice()),
      ],
      child: const VoxoraApp(),
    ),
  );
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(VoxoraApp)))
      .read(appRouterProvider)
      .go(AppRoutes.practice);
  await tester.pumpAndSettle();
}

/// The listening animation never settles, so pump a fixed time instead.
Future<void> _step(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    120,
    scrollable: find.byType(Scrollable).first,
  );
  await _step(tester);
  await tester.tap(finder);
  await _step(tester);
}

Finder get _agreement => find.textContaining('I agree that my microphone');
Finder get _ask => find.text('Ask me a question');
Finder get _field => find.byKey(const ValueKey('practice-answer'));

PracticeAttempt _marked(String topic, int score) => PracticeAttempt(
  id: '$topic$score',
  topic: topic,
  difficulty: InterviewDifficulty.foundational,
  question: 'Q',
  createdAt: DateTime(2026),
  score: score,
);

void main() {
  testWidgets('asks for consent once, marks an answer, and tracks progress', (
    tester,
  ) async {
    final practice = FakePractice();
    await _open(tester, practice);
    await _tap(tester, _ask);
    expect(practice.requestIds, isEmpty, reason: 'consent comes first');

    await _tap(tester, _agreement);
    expect(_agreement, findsNothing);
    await _tap(tester, _ask);
    expect(find.textContaining('What happens to the TLB'), findsOneWidget);

    await _tap(tester, find.text('Mark my answer'));
    expect(find.text('Say or type an answer first.'), findsOneWidget);

    await tester.enterText(_field, 'It is flushed.');
    await _tap(tester, find.text('Mark my answer'));
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('Correct enough to pass'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Address space identifiers'),
      100,
      scrollable: find.byType(Scrollable).first,
    );

    await _tap(tester, find.text('Try this one again'));
    expect(practice.attempts, hasLength(2));
    expect(find.textContaining('What happens to the TLB'), findsOneWidget);
    await _tap(tester, find.text('Choose another topic'));
    await tester.scrollUntilVisible(
      find.text('1/1 correct'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
  });

  testWidgets('a failed request keeps the answer and reuses its request id', (
    tester,
  ) async {
    final practice = FakePractice()..fails = true;
    await _open(tester, practice);
    await _tap(tester, _agreement);
    await _tap(tester, _ask);
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await _step(tester);
    expect(find.text('No connection.'), findsOneWidget);
    practice.fails = false;
    await _tap(tester, _ask);
    expect(practice.requestIds.toSet(), hasLength(1));

    practice.fails = true;
    await tester.enterText(_field, 'Kept.');
    await _tap(tester, find.text('Mark my answer'));
    expect(find.text('No connection.'), findsOneWidget);
    expect(find.text('Kept.'), findsOneWidget);
  });

  testWidgets('takes a spoken answer and falls back to typing', (tester) async {
    final voice = FakeVoice();
    final practice = FakePractice();
    await _open(tester, practice, voice: voice);
    await _tap(tester, _agreement);
    await _tap(tester, _ask);
    await _tap(tester, find.text('Answer by voice'));
    voice.hear('it gets flushed');
    await _step(tester);
    await _tap(tester, find.text('Stop recording'));
    expect(find.text('it gets flushed'), findsOneWidget);

    await _tap(tester, find.text('Answer by voice'));
    voice.fail(VoiceProblem.permissionDenied);
    await _step(tester);
    expect(find.textContaining('Microphone access is off'), findsOneWidget);
    expect(_field, findsOneWidget);
  });

  for (final scale in const [1.0, 1.5]) {
    testWidgets('question and result fit a small phone at $scale', (
      tester,
    ) async {
      await _open(
        tester,
        FakePractice(),
        size: const Size(320, 640),
        textScale: scale,
      );
      await _tap(tester, _agreement);
      await _tap(tester, find.text('Timed'));
      await _tap(tester, _ask);
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('01:5'), findsOneWidget);
      await tester.enterText(_field, 'It is flushed.');
      await _tap(tester, find.text('Mark my answer'));
      await _tap(tester, find.text('Topics and progress'));
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await _step(tester);
      expect(tester.takeException(), isNull);
    });
  }

  test('mastery averages recent answers per topic', () {
    final topics = TopicMastery.from([
      _marked('DBMS', 90),
      for (var i = 0; i < 12; i++) _marked('OS', i < 10 ? 70 : 0),
    ]);
    expect(topics.map((t) => t.topic), ['OS', 'DBMS']);
    expect(topics.first.average, 70);
    expect(topics.first.correct, 10);
    expect(topics.first.answered, 12);
  });
}
