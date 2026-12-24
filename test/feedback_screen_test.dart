import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/app/config/app_constants.dart';
import 'package:voxora/app/router/app_router.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/mock/sample_data.dart';
import 'package:voxora/core/services/session_history_repository.dart';
import 'package:voxora/core/state/session_history_controller.dart';

import 'support/session_factory.dart';

Future<ProviderContainer> _openFeedback(
  WidgetTester tester,
  String sessionId, {
  SessionHistoryRepository? repository,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (repository != null)
          sessionHistoryRepositoryProvider.overrideWithValue(repository),
      ],
      child: const VoxoraApp(),
    ),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(VoxoraApp)),
  );
  container.read(appRouterProvider).push(AppRoutes.feedbackFor(sessionId));
  await tester.pumpAndSettle();
  return container;
}

Future<void> _scrollTo(WidgetTester tester, String text) async {
  await tester.scrollUntilVisible(
    find.text(text),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the stored evaluation, labelled as a sample', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final session = VoxoraSampleData.sessions.first;

    await _openFeedback(tester, session.id);

    expect(find.textContaining('Sample session.'), findsOneWidget);
    expect(find.text(session.topic), findsOneWidget);
    expect(find.text('${session.overallScore}%'), findsOneWidget);
    expect(find.text(session.id), findsOneWidget);
    for (final criterion in session.rubric) {
      await _scrollTo(tester, criterion.summary);
    }
    await _scrollTo(tester, session.strengths.last);
    await _scrollTo(tester, session.improvements.last);
    await _scrollTo(tester, session.transcript.last.text);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reports missing evaluation parts instead of inventing them', (
    tester,
  ) async {
    await _openFeedback(
      tester,
      'VX-1',
      repository: FlakySessionRepository()..isFailing = false,
    );

    expect(find.textContaining('Sample session.'), findsNothing);
    expect(find.text('No rubric scores were recorded.'), findsOneWidget);
    await _scrollTo(tester, 'No strengths were recorded.');
    await _scrollTo(tester, 'No focus areas were recorded.');
    await _scrollTo(tester, 'No transcript was recorded.');
  });

  testWidgets('shows a session as soon as it is saved', (tester) async {
    final container = await _openFeedback(tester, 'VX-3000');
    expect(find.text('Session not found'), findsOneWidget);

    await container
        .read(sessionRecordsProvider.notifier)
        .saveSession(
          buildSession(
            id: 'VX-3000',
            topic: 'Compiler Design',
            score: 58,
            rubric: [criterion('Reasoning Depth', 55)],
          ),
        );
    await tester.pumpAndSettle();

    expect(find.text('Compiler Design'), findsOneWidget);
    expect(find.text('58%'), findsOneWidget);
    expect(find.text('55%'), findsOneWidget);
  });

  testWidgets('links to history when the session is unknown', (tester) async {
    await _openFeedback(tester, 'VX-404');

    await tester.tap(find.text('Open history'));
    await tester.pumpAndSettle();
    expect(find.text('Interview history'), findsOneWidget);
  });

  testWidgets('retries when records cannot load', (tester) async {
    final repository = FlakySessionRepository();
    await _openFeedback(tester, 'VX-1', repository: repository);
    expect(find.text('Could not load this report'), findsOneWidget);

    repository.isFailing = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('80%'), findsOneWidget);
  });
}
