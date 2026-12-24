import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/app/config/app_constants.dart';
import 'package:voxora/app/router/app_router.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/services/profile_repository.dart';
import 'package:voxora/core/services/resume_repository.dart';
import 'package:voxora/core/theme/voxora_theme.dart';
import 'package:voxora/features/profile/application/profile_validators.dart';
import 'package:voxora/features/profile/presentation/profile_screen.dart';

class _FakeProfileRepository implements ProfileRepository {
  _FakeProfileRepository({this.saved = const UserProfile()});

  UserProfile saved;
  bool failsToLoad = false;
  bool failsToSave = false;

  @override
  bool get isPersistent => true;

  @override
  Future<UserProfile> loadProfile() async {
    if (failsToLoad) throw Exception('Storage unavailable');
    return saved;
  }

  @override
  Future<void> saveProfile(UserProfile profile) async {
    if (failsToSave) throw Exception('Storage unavailable');
    saved = profile;
  }

  @override
  Future<void> clearProfile() async => saved = const UserProfile();
}

Future<void> _pumpProfile(
  WidgetTester tester,
  ProfileRepository repository, {
  ResumeRepository? resumeRepository,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        profileRepositoryProvider.overrideWithValue(repository),
        if (resumeRepository != null)
          resumeRepositoryProvider.overrideWithValue(resumeRepository),
      ],
      child: MaterialApp(
        theme: VoxoraTheme.dark(),
        home: const ProfileScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, String label) async {
  // Lets a focused field finish scrolling into view before scrolling away.
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

final Finder _nameField = find.byKey(const ValueKey('profile-name'));
final Finder _skillField = find.byKey(const ValueKey('profile-skill-input'));

void main() {
  group('UserProfile', () {
    test('derives initials and first name', () {
      expect(const UserProfile().initials, isEmpty);
      expect(const UserProfile(fullName: 'priya').initials, 'P');

      const profile = UserProfile(fullName: ' Priya  Anand Nair ');
      expect(profile.initials, 'PN');
      expect(profile.firstName, 'Priya');
    });

    test('round-trips through local storage', () async {
      final repository = LocalProfileRepository(InMemoryKeyValueStore());
      const profile = UserProfile(
        fullName: 'Priya Nair',
        targetRole: 'Backend Developer',
        college: 'City College',
        degree: 'MCA',
        branch: 'Computer Applications',
        academicYear: '2nd Year',
        graduationYear: 2027,
        skills: ['Dart', 'Go'],
        introduction: 'Building a compiler.',
      );

      await repository.saveProfile(profile);
      expect(await repository.loadProfile(), profile);

      await repository.clearProfile();
      expect((await repository.loadProfile()).isEmpty, isTrue);
    });

    test('treats malformed stored data as an empty profile', () async {
      final store = InMemoryKeyValueStore();
      await store.write(LocalProfileRepository.storageKey, 'not json');

      expect(
        (await LocalProfileRepository(store).loadProfile()).isEmpty,
        isTrue,
      );
    });
  });

  test('ProfileValidators reject missing, long, and duplicate values', () {
    expect(ProfileValidators.fullName('  '), isNotNull);
    expect(ProfileValidators.fullName('P'), isNotNull);
    expect(ProfileValidators.fullName('Priya Nair'), isNull);
    expect(ProfileValidators.optionalText(''), isNull);
    expect(ProfileValidators.optionalText('x' * 101), isNotNull);
    expect(ProfileValidators.newSkill(' dart ', ['Dart']), isNotNull);
    expect(ProfileValidators.newSkill('Go', ['Dart']), isNull);
  });

  testWidgets('starts empty, validates, and saves a new profile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final repository = _FakeProfileRepository();
    await _pumpProfile(tester, repository);

    expect(find.text('Set up your profile'), findsOneWidget);
    await _tapVisible(tester, 'Add your details');

    await _tapVisible(tester, 'Save profile');
    expect(find.text('Enter your full name'), findsOneWidget);
    expect(repository.saved.isEmpty, isTrue);

    await tester.enterText(_nameField, 'Priya Nair');
    await tester.enterText(_skillField, 'Kafka');
    await _tapVisible(tester, 'Add');
    await _tapVisible(tester, 'Save profile');

    expect(repository.saved.fullName, 'Priya Nair');
    expect(repository.saved.skills, ['Kafka']);
    expect(find.text('Priya Nair'), findsOneWidget);
    expect(find.text('PN'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('imports resume skills without duplicates', (tester) async {
    await _pumpProfile(
      tester,
      _FakeProfileRepository(
        saved: const UserProfile(fullName: 'Priya Nair', skills: ['dart']),
      ),
      resumeRepository: MockResumeRepository(
        initialDetails: ResumeDocumentDetails(
          profile: ResumeProfile(
            fileName: 'Priya.pdf',
            status: ResumeStatus.ready,
            updatedAt: DateTime(2026, 12),
            fileSizeKb: 120,
            skillsDetected: 2,
            projectsDetected: 0,
          ),
          skills: const ['Dart', 'PostgreSQL'],
          projects: const [],
        ),
      ),
    );
    await tester.tap(find.byTooltip('Edit profile'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, 'Import from resume');

    expect(find.text('PostgreSQL'), findsOneWidget);
    expect(find.text('dart'), findsOneWidget);
    expect(find.text('Dart'), findsNothing);
  });

  testWidgets('never imports sample resume skills', (tester) async {
    await _pumpProfile(
      tester,
      _FakeProfileRepository(saved: const UserProfile(fullName: 'Priya Nair')),
    );
    await tester.tap(find.byTooltip('Edit profile'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, 'Import from resume');

    expect(find.textContaining('Only a sample resume'), findsOneWidget);
    expect(find.text('PostgreSQL'), findsNothing);
  });

  testWidgets('keeps edits and reports a failed save', (tester) async {
    final repository = _FakeProfileRepository(
      saved: const UserProfile(fullName: 'Priya Nair'),
    )..failsToSave = true;
    await _pumpProfile(tester, repository);

    await tester.tap(find.byTooltip('Edit profile'));
    await tester.pumpAndSettle();
    await tester.enterText(_nameField, 'Priya Menon');
    await _tapVisible(tester, 'Save profile');

    expect(find.textContaining('could not be saved'), findsOneWidget);
    expect(find.text('Priya Menon'), findsOneWidget);
    expect(repository.saved.fullName, 'Priya Nair');
  });

  testWidgets('confirms before discarding edits', (tester) async {
    await _pumpProfile(
      tester,
      _FakeProfileRepository(saved: const UserProfile(fullName: 'Priya Nair')),
    );
    await tester.tap(find.byTooltip('Edit profile'));
    await tester.pumpAndSettle();
    await tester.enterText(_nameField, 'Someone Else');

    await _tapVisible(tester, 'Cancel');
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Someone Else'), findsOneWidget);

    await _tapVisible(tester, 'Cancel');
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Priya Nair'), findsOneWidget);
    expect(find.text('Someone Else'), findsNothing);
  });

  testWidgets('retries after a load failure', (tester) async {
    final repository = _FakeProfileRepository()..failsToLoad = true;
    await _pumpProfile(tester, repository);
    expect(find.text('Could not load your profile'), findsOneWidget);

    repository.failsToLoad = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Set up your profile'), findsOneWidget);
  });

  testWidgets('a saved name appears across the app', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(
            _FakeProfileRepository(
              saved: const UserProfile(fullName: 'Priya Nair'),
            ),
          ),
        ],
        child: const VoxoraApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Good morning, Priya.'), findsOneWidget);

    ProviderScope.containerOf(tester.element(find.byType(VoxoraApp)))
        .read(appRouterProvider)
        .push(AppRoutes.profile);
    await tester.pumpAndSettle();
    expect(find.text('Priya Nair'), findsOneWidget);
  });
}
