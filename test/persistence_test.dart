import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/services/profile_repository.dart';
import 'package:voxora/core/services/settings_repository.dart';
import 'package:voxora/core/services/shared_preferences_store.dart';
import 'package:voxora/core/state/app_settings_controller.dart';
import 'package:voxora/core/state/user_profile_controller.dart';
import 'package:voxora/features/setup/application/session_setup_controller.dart';
import 'package:voxora/main.dart' as app;

const _profile = UserProfile(
  fullName: 'Priya Nair',
  targetRole: 'Backend Developer',
  graduationYear: 2027,
  skills: ['Dart', 'Go'],
);

const _settings = AppSettings(
  textSize: TextSizePreference.large,
  notificationsEnabled: false,
  readsAloud: false,
  speechRate: SpeechRate.fast,
  interviewDefaults: InterviewDefaults(
    difficulty: InterviewDifficulty.rigorous,
    targetQuestions: 10,
  ),
);

/// A fresh container with a new store stands in for a restarted app process.
ProviderContainer _launch() => ProviderContainer(
  overrides: [
    keyValueStoreProvider.overrideWithValue(SharedPreferencesStore()),
  ],
);

/// Delays the first write and fails any write of [_poison].
class _SlowFirstWrite implements SharedPreferencesAsync {
  static const String _poison = 'fail';

  final List<String> attempted = [];
  final List<String> written = [];

  @override
  Future<void> setString(String key, String value) async {
    attempted.add(value);
    if (attempted.length == 1) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    if (value == _poison) throw Exception('Disk full');
    written.add(value);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('profile and settings survive an app restart', () async {
    final firstRun = _launch();
    await firstRun.read(userProfileProvider.future);
    await firstRun.read(appSettingsProvider.future);
    await firstRun.read(userProfileProvider.notifier).save(_profile);
    await firstRun.read(appSettingsProvider.notifier).save(_settings);
    firstRun.dispose();

    final secondRun = _launch();
    addTearDown(secondRun.dispose);
    expect(await secondRun.read(userProfileProvider.future), _profile);
    expect(await secondRun.read(appSettingsProvider.future), _settings);

    final setup = secondRun.read(sessionSetupProvider);
    expect(setup.difficulty, InterviewDifficulty.rigorous);
    expect(setup.targetQuestions, 10);
  });

  test('a deleted profile stays deleted after a restart', () async {
    final firstRun = _launch();
    await firstRun.read(userProfileProvider.future);
    await firstRun.read(userProfileProvider.notifier).save(_profile);
    await firstRun.read(userProfileProvider.notifier).clear();
    firstRun.dispose();

    final secondRun = _launch();
    addTearDown(secondRun.dispose);
    expect((await secondRun.read(userProfileProvider.future)).isEmpty, isTrue);
  });

  test(
    'writes are stored in order, and a failure does not block them',
    () async {
      final preferences = _SlowFirstWrite();
      final store = SharedPreferencesStore(preferences);

      final first = store.write('key', 'first');
      final failed = store.write('key', 'fail');
      final last = store.write('key', 'last');

      await expectLater(failed, throwsException);
      await Future.wait([first, last]);
      expect(preferences.written, ['first', 'last']);
    },
  );

  testWidgets('the real entry point uses persistent storage', (tester) async {
    await LocalProfileRepository(SharedPreferencesStore())
        .saveProfile(_profile);

    await app.main();
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(VoxoraApp)),
    );
    expect(container.read(keyValueStoreProvider).isPersistent, isTrue);
    expect(find.text('Good morning, Priya.'), findsOneWidget);
    expect(find.text('PN'), findsOneWidget);
  });
}
