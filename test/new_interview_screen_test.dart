import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voxora/app/app.dart';
import 'package:voxora/core/theme/voxora_theme.dart';
import 'package:voxora/features/setup/presentation/new_interview_screen.dart';

void main() {
  testWidgets(
    'NewInterviewScreen renders all sections on 360x800 without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: VoxoraTheme.dark(),
            home: const Scaffold(body: NewInterviewScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Start new interview'), findsOneWidget);
      expect(find.text('Interview type'), findsOneWidget);
      expect(find.text('Resume context'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Continue to briefing'), 240);
      expect(find.text('Continue to briefing'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Selecting options updates summary and navigates to briefing', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: VoxoraApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('New Interview'));
    await tester.pumpAndSettle();

    // Switch mode to Project Defence -> shows repository attachment card.
    await tester.scrollUntilVisible(find.text('Project Defence'), 160);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Project Defence'));
    await tester.pumpAndSettle();
    expect(find.text('Attach project repository'), findsOneWidget);

    // Choose Rigorous difficulty, 20m duration, 8 questions, enable pressure timer.
    await tester.scrollUntilVisible(find.text('Rigorous'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rigorous'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('20m'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('20m'));
    await tester.tap(find.text('8 Qs'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Pressure timer'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pressure timer'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Continue to briefing'), 200);
    await tester.pumpAndSettle();
    expect(find.text('Pressure'), findsOneWidget);
    expect(find.text('Rigorous · 20m · 8 questions'), findsOneWidget);

    await tester.tap(find.text('Continue to briefing'));
    await tester.pumpAndSettle();
    expect(find.text('Ready check'), findsOneWidget);
  });
}
