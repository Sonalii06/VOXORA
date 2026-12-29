import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/services/dashboard_repository.dart';
import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/state/performance_analytics.dart';
import 'package:voxora/core/state/session_history_controller.dart';
import 'package:voxora/core/widgets/voxora_telemetry_tile.dart';

import 'support/session_factory.dart';

class _EmptyDashboardRepo implements DashboardRepository {
  @override
  Future<DashboardSnapshot> fetchOverview() async {
    return const DashboardSnapshot();
  }
}

class _FailingDashboardRepo implements DashboardRepository {
  int attempts = 0;

  @override
  Future<DashboardSnapshot> fetchOverview() async {
    attempts++;
    throw Exception('Network unavailable');
  }
}

void main() {
  testWidgets(
    'Dashboard renders key sections on compact phone without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const ProviderScope(child: VoxoraApp()));
      await tester.pumpAndSettle();

      expect(find.text('Good morning.'), findsOneWidget);
      expect(find.text('Practise one question'), findsOneWidget);
      expect(find.text('Start mock viva'), findsOneWidget);
      expect(find.widgetWithText(VoxoraTelemetryTile, '3'), findsOneWidget);
      expect(find.widgetWithText(VoxoraTelemetryTile, '84%'), findsOneWidget);
      expect(
        find.widgetWithText(VoxoraTelemetryTile, '47m 10s'),
        findsOneWidget,
      );
      expect(find.textContaining('sample data'), findsOneWidget);
      expect(find.text('Mock Viva'), findsOneWidget);
      expect(find.text('Technical Interview'), findsOneWidget);
      expect(find.text('Placement Interview'), findsOneWidget);
      expect(find.text('Project Defence'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Readiness trend'), 240);
      expect(find.text('Readiness trend'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Sample_Resume.pdf'), 240);
      expect(find.text('Sample_Resume.pdf'), findsOneWidget);
      expect(find.text('Sample resume, not yours'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Operating Systems'), 240);
      expect(find.text('Operating Systems'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Dashboard quick option routes to setup with selected mode', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: VoxoraApp()));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Project Defence'), 160);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Project Defence'));
    await tester.pumpAndSettle();

    expect(find.text('Start new interview'), findsOneWidget);
    expect(find.text('Attach project repository'), findsOneWidget);
  });

  testWidgets('Dashboard renders empty state when candidate has no sessions', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(_EmptyDashboardRepo()),
          sessionHistoryRepositoryProvider.overrideWithValue(
            MockSessionHistoryRepository(initialSessions: const []),
          ),
        ],
        child: const VoxoraApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.widgetWithText(VoxoraTelemetryTile, '0'), findsOneWidget);
    expect(find.widgetWithText(VoxoraTelemetryTile, '–'), findsNWidgets(2));
    expect(find.textContaining('sample data'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Complete at least 2 sessions to plot your trend.'),
      240,
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('No resume uploaded'), 240);
    expect(find.text('No resume uploaded'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('No sessions recorded'), 240);
    expect(find.text('No sessions recorded'), findsOneWidget);
  });

  testWidgets('Dashboard renders error state and retries fetch on tap', (
    tester,
  ) async {
    final repo = _FailingDashboardRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [dashboardRepositoryProvider.overrideWithValue(repo)],
        child: const VoxoraApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load overview'), findsOneWidget);
    expect(repo.attempts, 1);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(repo.attempts, 2);
  });

  testWidgets(
    'a saved session updates Overview, History, and Performance alike',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: VoxoraApp()));
      await tester.pumpAndSettle();

      Finder tile(String label, String value) => find.ancestor(
        of: find.text(value),
        matching: find.widgetWithText(VoxoraTelemetryTile, label),
      );

      Future<void> expectEverywhere({
        required int count,
        required String average,
        required String practice,
      }) async {
        await tester.tap(find.text('Overview').last);
        await tester.pumpAndSettle();
        expect(tile('Interviews', '$count'), findsOneWidget);
        expect(tile('Readiness', average), findsOneWidget);
        expect(tile('Practice', practice), findsOneWidget);

        await tester.tap(find.text('History').last);
        await tester.pumpAndSettle();
        expect(find.text('$count sessions'), findsOneWidget);

        await tester.tap(find.text('Performance').last);
        await tester.pumpAndSettle();
        expect(find.text('Based on $count scored sessions'), findsOneWidget);
        expect(tile('Average score', average), findsOneWidget);
        expect(tile('Practice time', practice), findsOneWidget);
      }

      await expectEverywhere(count: 3, average: '84%', practice: '47m 10s');

      // Saved while Performance is open, so the other tabs update off screen.
      await ProviderScope.containerOf(tester.element(find.byType(VoxoraApp)))
          .read(sessionRecordsProvider.notifier)
          .saveSession(
            buildSession(
              id: 'VX-3000',
              topic: 'Compiler Design',
              score: 40,
              completedAt: DateTime(2026, 12, 22),
            ),
          );
      await tester.pumpAndSettle();

      // (84 + 76 + 91 + 40) / 4 = 72.75
      await expectEverywhere(count: 4, average: '73%', practice: '57m 10s');

      await tester.tap(find.text('Overview').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Compiler Design'), 240);
      expect(find.text('Database Management Systems'), findsNothing);
    },
  );

  test('Overview metrics come from the shared session analytics', () async {
    final container = ProviderContainer(
      overrides: [
        sessionHistoryRepositoryProvider.overrideWithValue(
          MockSessionHistoryRepository(
            initialSessions: [buildSession(id: 'VX-1', score: 62)],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final records = await container.read(sessionRecordsProvider.future);
    final analytics = container.read(performanceAnalyticsProvider).requireValue;

    expect(analytics.sessions, records);
    expect(analytics.averageScore, 62);
  });

  testWidgets('Dashboard retries when session records cannot load', (
    tester,
  ) async {
    final repository = FlakySessionRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionHistoryRepositoryProvider.overrideWithValue(repository),
        ],
        child: const VoxoraApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not load overview'), findsOneWidget);

    repository.isFailing = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(VoxoraTelemetryTile, '80%'), findsOneWidget);
    expect(find.textContaining('sample data'), findsNothing);
  });

  testWidgets('quick search and notifications label sample content', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: VoxoraApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Sample'), findsNWidgets(2));
    expect(find.textContaining('4h 35m'), findsNothing);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Search sessions and topics'));
    await tester.pumpAndSettle();
    expect(find.text('SAMPLE SESSIONS'), findsOneWidget);
  });
}
