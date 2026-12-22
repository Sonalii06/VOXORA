import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/services/dashboard_repository.dart';
import 'package:voxora/core/services/interview_models.dart';

class _EmptyDashboardRepo implements DashboardRepository {
  @override
  Future<DashboardSnapshot> fetchOverview() async {
    return const DashboardSnapshot(
      candidateFirstName: 'Alex',
      candidateFullName: 'Alex Rivera',
      candidateInitials: 'AR',
      totalInterviews: 0,
      averageReadiness: 0,
      totalPracticeDuration: Duration.zero,
      readinessDelta: 0,
      recentSessions: [],
      trendPoints: [],
    );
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
  testWidgets('Dashboard renders key sections on compact phone without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const ProviderScope(child: VoxoraApp()));
    await tester.pumpAndSettle();

    expect(find.text('Good morning, Alex.'), findsOneWidget);
    expect(find.text('Ready to sharpen your interview skills?'), findsOneWidget);
    expect(find.text('Start mock viva'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('86%'), findsOneWidget);
    expect(find.text('4h 35m'), findsOneWidget);
    expect(find.text('Mock Viva'), findsOneWidget);
    expect(find.text('Technical Interview'), findsOneWidget);
    expect(find.text('Placement Interview'), findsOneWidget);
    expect(find.text('Project Defence'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Readiness trend'), 240);
    expect(find.text('Readiness trend'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Alex_Rivera_Resume_2026.pdf'), 240);
    expect(find.text('Alex_Rivera_Resume_2026.pdf'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Operating Systems'), 240);
    expect(find.text('Operating Systems'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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
        ],
        child: const VoxoraApp(),
      ),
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
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(repo),
        ],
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
}
