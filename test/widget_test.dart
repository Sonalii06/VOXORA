import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/mock/sample_data.dart';
import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/utils/formatters.dart';

void main() {
  testWidgets('VoxoraApp boots into mobile shell and switches tabs', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: VoxoraApp()));
    await tester.pumpAndSettle();

    expect(find.text('VOXORA'), findsOneWidget);
    expect(find.text('/'), findsOneWidget);

    await tester.tap(find.text('Setup'));
    await tester.pumpAndSettle();
    expect(find.text('/setup'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('/history'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('/profile'), findsOneWidget);
  });

  test('VoxoraFormatters formats durations and telemetry accurately', () {
    expect(VoxoraFormatters.timer(const Duration(seconds: 9)), '00:09');
    expect(
      VoxoraFormatters.timer(const Duration(minutes: 14, seconds: 20)),
      '14:20',
    );
    expect(
      VoxoraFormatters.timer(
        const Duration(hours: 1, minutes: 2, seconds: 5),
      ),
      '01:02:05',
    );
    expect(
      VoxoraFormatters.durationLabel(const Duration(minutes: 12)),
      '12m',
    );
    expect(VoxoraFormatters.latencyMs(240), '240 ms');
    expect(VoxoraFormatters.percent(83.6), '84%');
  });

  test('MockInterviewEngine produces opening and follow-up turns', () async {
    final engine = MockInterviewEngine();
    const config = SessionConfiguration(
      mode: InterviewMode.viva,
      topic: 'Operating Systems',
      difficulty: InterviewDifficulty.intermediate,
      targetQuestions: 2,
      targetDuration: Duration(minutes: 10),
    );

    final opening = await engine.startSession(config);
    expect(opening.speaker, TranscriptSpeaker.interviewer);

    final followUp = await engine.submitResponse(
      configuration: config,
      turnIndex: 1,
      candidateResponse: 'Processes isolate memory spaces.',
    );
    expect(followUp, isNotNull);

    final done = await engine.submitResponse(
      configuration: config,
      turnIndex: 2,
      candidateResponse: 'Threads share the heap.',
    );
    expect(done, isNull);
    expect(VoxoraSampleData.sessions, isNotEmpty);
  });
}
