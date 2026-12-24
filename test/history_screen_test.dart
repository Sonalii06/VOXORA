import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/widgets/voxora_choice_chip.dart';
import 'package:voxora/features/history/application/history_filter_controller.dart';

import 'support/session_factory.dart';

Future<void> _openHistory(
  WidgetTester tester, {
  List<Override> overrides = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(overrides: overrides, child: const VoxoraApp()),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('History'));
  await tester.pumpAndSettle();
}

void main() {
  group('HistoryFilter', () {
    final older = buildSession(
      id: 'VX-1',
      completedAt: DateTime(2026, 12),
      score: 90,
    );
    final middle = buildSession(
      id: 'VX-2',
      topic: 'System Design',
      mode: InterviewMode.technical,
      completedAt: DateTime(2026, 12, 5),
      score: 60,
      questionsAnswered: 3,
    );
    final newest = buildSession(
      id: 'VX-3',
      topic: 'Computer Networks',
      completedAt: DateTime(2026, 12, 9),
      score: 90,
    );
    final sessions = [middle, older, newest];

    List<String> idsFor(HistoryFilter filter) => [
      for (final session in filter.apply(sessions)) session.id,
    ];

    test('sorts by date and score, breaking score ties by recency', () {
      expect(idsFor(const HistoryFilter()), ['VX-3', 'VX-2', 'VX-1']);
      expect(idsFor(const HistoryFilter(sort: HistorySort.oldest)), [
        'VX-1',
        'VX-2',
        'VX-3',
      ]);
      expect(idsFor(const HistoryFilter(sort: HistorySort.highestScore)), [
        'VX-3',
        'VX-1',
        'VX-2',
      ]);
      expect(idsFor(const HistoryFilter(sort: HistorySort.lowestScore)), [
        'VX-2',
        'VX-3',
        'VX-1',
      ]);
    });

    test('combines search, interview type, and status', () {
      expect(idsFor(const HistoryFilter(query: '  NETWORKS ')), ['VX-3']);
      expect(idsFor(const HistoryFilter(query: 'vx-1')), ['VX-1']);
      expect(idsFor(const HistoryFilter(mode: InterviewMode.technical)), [
        'VX-2',
      ]);
      expect(idsFor(const HistoryFilter(status: HistoryStatusFilter.partial)), [
        'VX-2',
      ]);
      expect(
        idsFor(
          const HistoryFilter(query: 'networks', mode: InterviewMode.technical),
        ),
        isEmpty,
      );
    });
  });

  testWidgets('lists sample sessions on a compact phone without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _openHistory(tester);

    expect(find.text('Interview history'), findsOneWidget);
    expect(find.text('3 sessions'), findsOneWidget);
    expect(find.textContaining('Sample sessions'), findsOneWidget);
    expect(find.text('Operating Systems'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('VX-2031'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('searches, filters by type, and clears filters', (tester) async {
    await _openHistory(tester);

    await tester.enterText(find.byType(TextField), 'database');
    await tester.pumpAndSettle();
    expect(find.text('Database Management Systems'), findsOneWidget);
    expect(find.text('Operating Systems'), findsNothing);
    expect(find.text('1 of 3 sessions'), findsOneWidget);

    await tester.tap(find.widgetWithText(VoxoraChoiceChip, 'Placement'));
    await tester.pumpAndSettle();
    expect(find.text('No matching sessions'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('3 sessions'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );
  });

  testWidgets('filters by status from the menu', (tester) async {
    await _openHistory(tester);

    await tester.tap(find.text('All statuses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Partial'));
    await tester.pumpAndSettle();

    expect(find.text('Backend Engineering (SDE-1)'), findsOneWidget);
    expect(find.text('1 of 3 sessions'), findsOneWidget);
  });

  testWidgets('opens the feedback route for the tapped session', (
    tester,
  ) async {
    await _openHistory(tester);

    await tester.tap(find.text('Operating Systems'));
    await tester.pumpAndSettle();

    expect(find.text('Feedback report'), findsOneWidget);
    expect(find.text('VX-2041'), findsOneWidget);
  });

  testWidgets('guides new users with no sessions', (tester) async {
    await _openHistory(
      tester,
      overrides: [
        sessionHistoryRepositoryProvider.overrideWithValue(
          MockSessionHistoryRepository(initialSessions: const []),
        ),
      ],
    );

    expect(find.text('No interviews yet'), findsOneWidget);
    await tester.tap(find.text('Start first interview'));
    await tester.pumpAndSettle();
    expect(find.text('Start new interview'), findsOneWidget);
  });

  testWidgets('recovers from a load failure on retry', (tester) async {
    final repository = FlakySessionRepository();
    await _openHistory(
      tester,
      overrides: [
        sessionHistoryRepositoryProvider.overrideWithValue(repository),
      ],
    );
    expect(find.text('Could not load history'), findsOneWidget);

    repository.isFailing = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('1 session'), findsOneWidget);
  });
}
