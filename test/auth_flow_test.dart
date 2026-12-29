import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/app/config/app_constants.dart';
import 'package:voxora/app/router/app_router.dart';
import 'package:voxora/core/mock/mock_services.dart';
import 'package:voxora/core/services/auth_repository.dart';
import 'package:voxora/core/services/data_export.dart';
import 'package:voxora/core/services/profile_repository.dart';
import 'package:voxora/core/theme/voxora_theme.dart';
import 'package:voxora/features/settings/presentation/widgets/account_section.dart';

import 'support/fake_auth.dart';

Future<ProviderContainer> _pump(
  WidgetTester tester,
  FakeAuth auth, {
  UserProfile profile = const UserProfile(),
}) async {
  final store = InMemoryKeyValueStore();
  await LocalProfileRepository(store).saveProfile(profile);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        keyValueStoreProvider.overrideWithValue(store),
      ],
      child: const VoxoraApp(),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(VoxoraApp)));
}

const String _agreement =
    'I have read and agree to the terms and privacy policy.';
final Finder _email = find.byKey(const ValueKey('auth-email'));
final Finder _password = find.byKey(const ValueKey('auth-password'));

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  for (final size in const [Size(360, 740), Size(1440, 900)]) {
    testWidgets('signed-out users see only the welcome page at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = await _pump(tester, FakeAuth());
      expect(find.text(AppConstants.tagline), findsOneWidget);

      container.read(appRouterProvider).go(AppRoutes.history);
      await tester.pumpAndSettle();
      expect(find.text(AppConstants.tagline), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('validates, reports a failure, then logs in', (tester) async {
    final auth = FakeAuth()..failure = 'That email and password do not match.';
    await _pump(tester, auth, profile: const UserProfile(fullName: 'Priya'));
    await _tap(tester, 'Log in');

    await _tap(tester, 'Log in');
    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);

    await tester.enterText(_email, 'priya@example.com');
    await tester.enterText(_password, 'secret-pass');
    await _tap(tester, 'Log in');
    expect(find.text(auth.failure!), findsOneWidget);

    auth.failure = null;
    await _tap(tester, 'Log in');
    expect(find.text('Good morning, Priya.'), findsOneWidget);
  });

  testWidgets('sign-up asks for email confirmation when required', (
    tester,
  ) async {
    await _pump(tester, FakeAuth()..needsConfirmation = true);
    await _tap(tester, 'Create your account');
    await tester.enterText(_email, 'priya@example.com');
    await tester.enterText(_password, 'short');
    await _tap(tester, 'Create account');
    expect(find.text('Use at least 8 characters'), findsOneWidget);

    await tester.enterText(_password, 'long-enough');
    await _tap(tester, 'Create account');
    expect(
      find.text('Agree to the terms and privacy policy to continue.'),
      findsOneWidget,
    );
    await _tap(tester, _agreement);
    await _tap(tester, 'Create account');
    expect(find.text('Confirm your email'), findsOneWidget);
  });

  testWidgets('new accounts set up a profile once, or skip it', (tester) async {
    final container = await _pump(tester, FakeAuth());
    await _tap(tester, 'Create your account');
    await tester.enterText(_email, 'priya@example.com');
    await tester.enterText(_password, 'long-enough');
    await _tap(tester, _agreement);
    await _tap(tester, 'Create account');
    expect(find.text("Let's get to know you"), findsOneWidget);

    await _tap(tester, 'Skip for now');
    expect(find.text('Good morning.'), findsOneWidget);
    container.read(appRouterProvider).go(AppRoutes.history);
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(find.text('Good morning.'), findsOneWidget);
  });

  testWidgets('a reset link leads to choosing a new password', (tester) async {
    final auth = FakeAuth();
    await _pump(tester, auth, profile: const UserProfile(fullName: 'Priya'));
    auth.emit(
      const AuthSession(user: FakeAuth.priya, isRecoveringPassword: true),
    );
    await tester.pumpAndSettle();
    expect(find.text('Choose a new password'), findsOneWidget);

    await tester.enterText(_password, 'brand-new-pass');
    await _tap(tester, 'Save password');
    expect(find.text('Good morning, Priya.'), findsOneWidget);
  });

  testWidgets('logging out and deleting return to the welcome page', (
    tester,
  ) async {
    final auth = FakeAuth(user: FakeAuth.priya);
    final container = await _pump(
      tester,
      auth,
      profile: const UserProfile(fullName: 'Priya'),
    );
    Future<void> openAccount() async {
      container.read(appRouterProvider).go(AppRoutes.settings);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Delete account and data'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }

    await openAccount();
    expect(find.text('priya@example.com'), findsOneWidget);
    await _tap(tester, 'Log out');
    expect(auth.signedOutEverywhere, isFalse);
    expect(find.text(AppConstants.tagline), findsOneWidget);

    auth.emit(const AuthSession(user: FakeAuth.priya));
    await tester.pumpAndSettle();
    await openAccount();
    await _tap(tester, 'Log out on every device');
    expect(auth.signedOutEverywhere, isTrue);

    auth.emit(const AuthSession(user: FakeAuth.priya));
    await tester.pumpAndSettle();
    await openAccount();
    await _tap(tester, 'Delete account and data');
    expect(auth.isDeleted, isFalse);
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(auth.isDeleted, isTrue);
    expect(find.text(AppConstants.tagline), findsOneWidget);
  });

  testWidgets('saves a readable copy of the account data', (tester) async {
    Uint8List? saved;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            FakeAuth(user: FakeAuth.priya),
          ),
          accountDataReaderProvider.overrideWithValue(
            () async => {
              'email': 'priya@example.com',
              'interviews': <Object>[],
            },
          ),
          fileSaverProvider.overrideWithValue((name, bytes) async {
            expect(name, 'voxora-data.json');
            saved = bytes;
            return true;
          }),
        ],
        child: MaterialApp(
          theme: VoxoraTheme.dark(),
          home: const Scaffold(
            body: SingleChildScrollView(child: AccountSection()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, 'Download my data');
    final json = jsonDecode(utf8.decode(saved!)) as Map<String, dynamic>;
    expect(json['email'], 'priya@example.com');
    expect(find.text('Your data was saved.'), findsOneWidget);
  });

  testWidgets('the policies are readable without signing in', (tester) async {
    final container = await _pump(tester, FakeAuth());
    for (final (route, title) in [
      (AppRoutes.privacy, 'Privacy policy'),
      (AppRoutes.terms, 'Terms of use'),
    ]) {
      container.read(appRouterProvider).go(route);
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
    }
  });
}
