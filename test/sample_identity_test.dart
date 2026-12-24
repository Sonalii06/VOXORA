import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/app/config/app_constants.dart';
import 'package:voxora/app/router/app_router.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/features/setup/application/resume_upload_controller.dart';

Future<ProviderContainer> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(const ProviderScope(child: VoxoraApp()));
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(VoxoraApp)));
}

void main() {
  testWidgets('no invented identity is shown without a saved profile', (
    tester,
  ) async {
    await _pumpApp(tester);
    expect(find.textContaining('Alex'), findsNothing);
    expect(find.text('AR'), findsNothing);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Alex'), findsNothing);

    await tester.tap(find.text('Set up your profile'));
    await tester.pumpAndSettle();
    expect(find.text('Add your details'), findsOneWidget);
  });

  test('everything the simulated resume service returns is a sample', () async {
    final repository = MockResumeRepository();
    expect((await repository.fetchActiveResume())!.profile.isSample, isTrue);

    final uploaded = await repository.uploadResume(
      fileName: 'mine.pdf',
      fileSizeKb: 10,
      roleTarget: 'Backend',
    );
    expect(uploaded.profile.isSample, isTrue);
  });

  testWidgets('New Interview labels the sample resume and tracks removal', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    await tester.tap(find.text('New Interview'));
    await tester.pumpAndSettle();
    expect(find.text('Sample resume, not yours'), findsOneWidget);
    expect(find.text('Ready'), findsNothing);

    await container.read(resumeUploadProvider.notifier).remove();
    await tester.pumpAndSettle();
    expect(find.text('No resume added'), findsOneWidget);
  });

  testWidgets('Overview stops showing a resume once it is removed', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    expect(
      container.read(dashboardOverviewProvider).value?.resume?.isSample,
      isTrue,
    );

    container.read(appRouterProvider).push(AppRoutes.resume);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    container.read(appRouterProvider).pop();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('No resume uploaded'), 240);
    final DashboardSnapshot? overview = container
        .read(dashboardOverviewProvider)
        .value;
    expect(overview?.resume, isNull);
  });
}
