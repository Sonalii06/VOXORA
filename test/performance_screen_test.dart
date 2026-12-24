import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/state/performance_analytics.dart';
import 'package:voxora/core/state/session_history_controller.dart';
import 'package:voxora/core/widgets/voxora_telemetry_tile.dart';
import 'package:voxora/features/performance/presentation/performance_screen.dart';

import 'support/session_factory.dart';

Future<void> _openPerformance(
  WidgetTester tester, {
  List<Override> overrides = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(overrides: overrides, child: const VoxoraApp()),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Performance'));
  await tester.pumpAndSettle();
}

void main() {
  group('PerformanceAnalytics', () {
    // A Wednesday, so the current week starts on Monday 21 December.
    final now = DateTime(2026, 12, 23, 18);

    test('reports no scores without sessions', () {
      final analytics = PerformanceAnalytics.fromSessions(const [], now: now);

      expect(analytics.isEmpty, isTrue);
      expect(analytics.averageScore, isNull);
      expect(analytics.bestScore, isNull);
      expect(analytics.latestDelta, isNull);
      expect(analytics.weeklyActivity, hasLength(6));
      expect(
        analytics.weeklyActivity.every((week) => week.sessionCount == 0),
        isTrue,
      );
    });

    test('omits the delta until there is an earlier session', () {
      final analytics = PerformanceAnalytics.fromSessions([
        buildSession(id: 'VX-1', score: 72),
      ], now: now);

      expect(analytics.averageScore, 72);
      expect(analytics.latestDelta, isNull);
    });

    test('derives every metric from the records', () {
      final analytics = PerformanceAnalytics.fromSessions([
        buildSession(
          id: 'latest',
          completedAt: DateTime(2026, 12, 21, 9),
          score: 90,
          mode: InterviewMode.technical,
          rubric: [criterion('Accuracy', 95), criterion('Pacing', 70)],
          strengths: ['Clear trade-offs'],
        ),
        buildSession(
          id: 'oldest',
          completedAt: DateTime(2026, 12, 14, 9),
          score: 60,
          questionsAnswered: 4,
          rubric: [criterion('Accuracy', 85), criterion('Clarity', 80)],
          strengths: ['Good definitions'],
        ),
        buildSession(
          id: 'middle',
          completedAt: DateTime(2026, 12, 20, 23, 59),
          score: 80,
        ),
      ], now: now);

      expect(analytics.sessions.map((s) => s.id), [
        'oldest',
        'middle',
        'latest',
      ]);
      expect(analytics.completedCount, 2);
      expect(analytics.averageScore, closeTo(76.67, 0.01));
      expect(analytics.bestScore, 90);
      expect(analytics.latestDelta, 20);
      expect(analytics.totalPractice, const Duration(minutes: 30));

      expect(analytics.dimensions.map((d) => d.label), [
        'Accuracy',
        'Clarity',
        'Pacing',
      ]);
      expect(analytics.dimensions.first.average, 90);
      expect(analytics.dimensions.first.sessionCount, 2);
      expect(analytics.strongest.single.label, 'Accuracy');
      expect(analytics.weakest.single.label, 'Pacing');
      expect(analytics.modes.map((m) => m.mode), [
        InterviewMode.viva,
        InterviewMode.technical,
      ]);
      expect(analytics.strengthNotes.map((n) => n.session.id), [
        'latest',
        'oldest',
      ]);

      expect(analytics.weeklyActivity.last.weekStart, DateTime(2026, 12, 21));
      expect(
        [for (final week in analytics.weeklyActivity) week.sessionCount],
        [0, 0, 0, 0, 2, 1],
      );
    });
  });

  testWidgets('renders every section on a compact phone without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _openPerformance(tester);

    expect(find.textContaining('sample sessions'), findsOneWidget);
    expect(find.widgetWithText(VoxoraTelemetryTile, '84%'), findsOneWidget);
    expect(find.widgetWithText(VoxoraTelemetryTile, '2 of 3'), findsOneWidget);

    for (final title in [
      'Score trend',
      'Evaluation dimensions',
      'Strengths',
      'Focus areas',
      'Interview types',
      'Interview activity',
    ]) {
      await tester.scrollUntilVisible(
        find.text(title),
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('lays out in columns on desktop without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _openPerformance(tester);

    final trend = tester.getTopLeft(find.text('Score trend'));
    final activity = tester.getTopLeft(find.text('Interview activity'));
    expect(activity.dy, trend.dy);
    expect(activity.dx, greaterThan(trend.dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('updates metrics when a session is saved', (tester) async {
    await _openPerformance(tester);
    expect(find.text('Based on 3 scored sessions'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PerformanceScreen)),
    );
    await container
        .read(sessionRecordsProvider.notifier)
        .saveSession(buildSession(id: 'VX-3000', score: 100));
    await tester.pumpAndSettle();

    expect(find.text('Based on 4 scored sessions'), findsOneWidget);
    expect(find.widgetWithText(VoxoraTelemetryTile, '100%'), findsOneWidget);
    expect(find.widgetWithText(VoxoraTelemetryTile, '3 of 4'), findsOneWidget);
  });

  testWidgets('shows an empty state for new users', (tester) async {
    await _openPerformance(
      tester,
      overrides: [
        sessionHistoryRepositoryProvider.overrideWithValue(
          MockSessionHistoryRepository(initialSessions: const []),
        ),
      ],
    );

    expect(find.text('No scores to analyse yet'), findsOneWidget);
  });

  testWidgets('explains a trend needs two sessions', (tester) async {
    await _openPerformance(
      tester,
      overrides: [
        sessionHistoryRepositoryProvider.overrideWithValue(
          MockSessionHistoryRepository(
            initialSessions: [buildSession(id: 'VX-1')],
          ),
        ),
      ],
    );

    expect(find.text('Based on 1 scored session'), findsOneWidget);
    expect(
      find.text('Complete at least 2 sessions to plot your trend.'),
      findsOneWidget,
    );
  });

  testWidgets('offers a retry when scores cannot load', (tester) async {
    final repository = FlakySessionRepository();
    await _openPerformance(
      tester,
      overrides: [
        sessionHistoryRepositoryProvider.overrideWithValue(repository),
      ],
    );
    expect(find.text('Could not load performance'), findsOneWidget);

    repository.isFailing = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Your progress'), findsOneWidget);
  });
}
