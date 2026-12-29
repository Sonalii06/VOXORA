import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/app/config/app_constants.dart';
import 'package:voxora/app/router/app_router.dart';
import 'package:voxora/core/theme/voxora_theme.dart';
import 'package:voxora/features/auth/presentation/auth_screen.dart';
import 'package:voxora/features/auth/presentation/welcome_screen.dart';

const Map<String, Size> _sizes = {
  'small phone': Size(320, 640),
  'phone': Size(390, 844),
  'landscape phone': Size(844, 390),
  'tablet': Size(820, 1180),
  'desktop': Size(1440, 900),
};

const List<double> _textScales = [1, 1.5];

/// Scrolls every page to its end; any overflow fails the test on its own.
Future<void> _scrollThrough(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    final scrollable = find.byType(Scrollable).hitTestable();
    if (scrollable.evaluate().isEmpty) return;
    await tester.drag(scrollable.first, const Offset(0, -500));
    await tester.pumpAndSettle();
  }
}

void main() {
  for (final MapEntry(key: name, value: size) in _sizes.entries) {
    for (final scale in _textScales) {
      void prepare(WidgetTester tester) {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }

      testWidgets('main screens fit a $name at text size $scale', (
        tester,
      ) async {
        prepare(tester);
        await tester.pumpWidget(const ProviderScope(child: VoxoraApp()));
        await tester.pumpAndSettle();
        final router = ProviderScope.containerOf(
          tester.element(find.byType(VoxoraApp)),
        ).read(appRouterProvider);
        for (final route in [
          AppRoutes.home,
          AppRoutes.setup,
          AppRoutes.history,
          AppRoutes.performance,
          AppRoutes.profile,
          AppRoutes.settings,
          AppRoutes.resume,
          AppRoutes.repository,
          AppRoutes.practice,
          AppRoutes.privacy,
          AppRoutes.terms,
          AppRoutes.preferences,
          AppRoutes.briefing,
          AppRoutes.feedbackFor('VX-2041'),
          AppRoutes.feedbackFor('missing'),
        ]) {
          router.go(route);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: route);
          await _scrollThrough(tester);
          expect(tester.takeException(), isNull, reason: '$route, scrolled');
        }
      });

      testWidgets('account screens fit a $name at text size $scale', (
        tester,
      ) async {
        prepare(tester);
        for (final screen in [
          const WelcomeScreen(),
          for (final mode in AuthMode.values) AuthScreen(mode: mode),
        ]) {
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(theme: VoxoraTheme.dark(), home: screen),
            ),
          );
          await tester.pumpAndSettle();
          await _scrollThrough(tester);
          expect(tester.takeException(), isNull, reason: '$screen');
        }
      });
    }
  }
}
