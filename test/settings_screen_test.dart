import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/app/config/app_constants.dart';
import 'package:voxora/app/router/app_router.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/services/settings_repository.dart';
import 'package:voxora/core/state/app_settings_controller.dart';
import 'package:voxora/features/settings/presentation/settings_screen.dart';
import 'package:voxora/features/setup/application/session_setup_controller.dart';

class _ReadOnlySettingsRepository implements SettingsRepository {
  @override
  bool get isPersistent => true;

  @override
  Future<AppSettings> loadSettings() async => const AppSettings();

  @override
  Future<void> saveSettings(AppSettings settings) async =>
      throw Exception('Storage unavailable');
}

Future<ProviderContainer> _openSettings(
  WidgetTester tester, {
  SettingsRepository? repository,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (repository != null)
          settingsRepositoryProvider.overrideWithValue(repository),
      ],
      child: const VoxoraApp(),
    ),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(VoxoraApp)),
  );
  container.read(appRouterProvider).push(AppRoutes.settings);
  await tester.pumpAndSettle();
  return container;
}

Future<void> _scrollTo(WidgetTester tester, String label) async {
  await tester.scrollUntilVisible(
    find.text(label),
    160,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  const customSettings = AppSettings(
    textSize: TextSizePreference.large,
    reduceMotion: true,
    notificationsEnabled: false,
    interviewDefaults: InterviewDefaults(
      difficulty: InterviewDifficulty.rigorous,
      targetDuration: Duration(minutes: 30),
      targetQuestions: 10,
      followUpProbing: false,
      pressureMode: true,
      useResumeContext: false,
      allowHints: true,
    ),
  );

  test('settings round-trip through local storage', () async {
    final repository = LocalSettingsRepository(InMemoryKeyValueStore());

    expect(await repository.loadSettings(), const AppSettings());
    await repository.saveSettings(customSettings);
    expect(await repository.loadSettings(), customSettings);
  });

  test('unknown stored values fall back to defaults', () {
    final settings = AppSettings.fromJson(const {
      'textSize': 'enormous',
      'reduceMotion': 'yes',
      'interviewDefaults': <String, dynamic>{'targetMinutes': -5},
    });

    expect(settings, const AppSettings());
  });

  test('interview defaults pre-fill new session setups', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final setup = container.listen(sessionSetupProvider, (_, _) {});
    await container.read(appSettingsProvider.future);
    expect(setup.read().difficulty, InterviewDifficulty.intermediate);

    await container.read(appSettingsProvider.notifier).save(customSettings);

    final configuration = setup.read();
    expect(configuration.difficulty, InterviewDifficulty.rigorous);
    expect(configuration.targetDuration, const Duration(minutes: 30));
    expect(configuration.targetQuestions, 10);
    expect(configuration.pressureMode, isTrue);
    expect(configuration.allowHints, isTrue);
  });

  test('changes made in quick succession are all kept', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(appSettingsProvider.future);
    final controller = container.read(appSettingsProvider.notifier);

    await Future.wait([
      controller.change((s) => s.copyWith(textSize: TextSizePreference.large)),
      controller.change((s) => s.copyWith(reduceMotion: true)),
    ]);

    final settings = container.read(currentAppSettingsProvider);
    expect(settings.textSize, TextSizePreference.large);
    expect(settings.reduceMotion, isTrue);
  });

  testWidgets('text size and reduced motion apply to the whole app', (
    tester,
  ) async {
    final container = await _openSettings(tester);

    await tester.tap(find.text('Large'));
    await tester.tap(find.text('Reduce motion'));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(SettingsScreen));
    expect(MediaQuery.textScalerOf(context).scale(100), closeTo(115, 0.01));
    expect(MediaQuery.disableAnimationsOf(context), isTrue);
    expect(container.read(currentAppSettingsProvider).reduceMotion, isTrue);
  });

  testWidgets('turning notifications off empties the bell sheet', (
    tester,
  ) async {
    final container = await _openSettings(tester);

    await _scrollTo(tester, 'In-app notifications');
    await tester.tap(find.text('In-app notifications'));
    await tester.pumpAndSettle();
    container.read(appRouterProvider).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();

    expect(find.text('Notifications are off'), findsOneWidget);
  });

  testWidgets('resets settings only after confirmation', (tester) async {
    final container = await _openSettings(tester);
    await container.read(appSettingsProvider.notifier).save(customSettings);
    await tester.pumpAndSettle();

    await _scrollTo(tester, 'Reset settings');
    await tester.tap(find.text('Reset settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(container.read(currentAppSettingsProvider), customSettings);

    await tester.tap(find.text('Reset settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(container.read(currentAppSettingsProvider), const AppSettings());
  });

  testWidgets('rolls back and reports a change that cannot be saved', (
    tester,
  ) async {
    final container = await _openSettings(
      tester,
      repository: _ReadOnlySettingsRepository(),
    );

    await tester.tap(find.text('Large'));
    await tester.pumpAndSettle();

    expect(find.text('That change could not be saved.'), findsOneWidget);
    expect(container.read(currentAppSettingsProvider), const AppSettings());
  });

  testWidgets('back returns to Overview when opened without history', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: VoxoraApp()));
    await tester.pumpAndSettle();
    ProviderScope.containerOf(tester.element(find.byType(VoxoraApp)))
        .read(appRouterProvider)
        .go(AppRoutes.settings);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsScreen), findsNothing);
    expect(find.text('Good morning.'), findsOneWidget);
  });

  testWidgets('labels the microphone check as a demo', (tester) async {
    await _openSettings(tester);

    await _scrollTo(tester, 'Check microphone');
    await tester.tap(find.text('Check microphone'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Demo voice service'), findsOneWidget);
  });

  testWidgets('renders on a compact phone without overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _openSettings(tester);
    await _scrollTo(tester, 'Open-source licenses');

    expect(find.text('v${AppConstants.version}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
