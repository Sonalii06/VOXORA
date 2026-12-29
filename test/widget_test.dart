import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/mock/sample_data.dart';
import 'package:voxora/core/services/interview_engine.dart';
import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/utils/formatters.dart';

void main() {
  testWidgets(
    'VoxoraApp boots into dashboard shell, switches tabs, and opens drawer',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: VoxoraApp()));
      await tester.pumpAndSettle();

      expect(find.text('Overview'), findsWidgets);
      expect(find.text('Good morning.'), findsOneWidget);

      await tester.tap(find.text('New Interview'));
      await tester.pumpAndSettle();
      expect(find.text('Start new interview'), findsOneWidget);

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('Interview history'), findsOneWidget);

      await tester.tap(find.text('Performance'));
      await tester.pumpAndSettle();
      expect(find.text('Your progress'), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.menu));
      await tester.pumpAndSettle();
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Practice'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Settings'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Settings'), findsOneWidget);
    },
  );

  test('VoxoraFormatters formats durations and telemetry accurately', () {
    expect(VoxoraFormatters.timer(const Duration(seconds: 9)), '00:09');
    expect(
      VoxoraFormatters.timer(const Duration(minutes: 14, seconds: 20)),
      '14:20',
    );
    expect(
      VoxoraFormatters.timer(const Duration(hours: 1, minutes: 2, seconds: 5)),
      '01:02:05',
    );
    expect(VoxoraFormatters.durationLabel(const Duration(minutes: 12)), '12m');
    expect(
      VoxoraFormatters.durationLabel(const Duration(hours: 4, minutes: 35)),
      '4h 35m',
    );
    expect(VoxoraFormatters.fileSizeKb(284), '284 KB');
    expect(VoxoraFormatters.fileSizeKb(2048), '2.0 MB');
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

    final opening = await engine.start(config, requestId: 'r');
    expect(opening.currentQuestion?.position, 1);

    final followUp = await engine.submitAnswer(
      sessionId: opening.sessionId,
      questionId: opening.currentQuestion!.id,
      answer: const InterviewAnswer(
        text: 'Processes isolate memory spaces.',
        mode: AnswerMode.text,
        duration: Duration(seconds: 5),
      ),
    );
    expect(followUp.currentQuestion?.position, 2);

    final done = await engine.submitAnswer(
      sessionId: opening.sessionId,
      questionId: followUp.currentQuestion!.id,
      answer: const InterviewAnswer(
        text: 'Threads share the heap.',
        mode: AnswerMode.text,
        duration: Duration(seconds: 5),
      ),
    );
    expect(done.currentQuestion, isNull);
    expect(VoxoraSampleData.sessions, isNotEmpty);
  });
}
