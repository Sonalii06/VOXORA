import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voxora/core/theme/voxora_theme.dart';
import 'package:voxora/features/setup/presentation/resume_upload_screen.dart';

void main() {
  testWidgets(
    'ResumeUploadScreen renders parsed details on 360x800 without overflow',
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
            home: const ResumeUploadScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Resume Upload'), findsOneWidget);
      expect(find.text('Sample_Resume.pdf'), findsOneWidget);
      expect(find.text('Sample'), findsOneWidget);
      expect(find.text('Ready'), findsNothing);
      expect(find.textContaining('sample resume, not yours'), findsOneWidget);

      final listScrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Detected skills'),
        240,
        scrollable: listScrollable,
      );
      expect(find.text('Detected skills'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('PulseDB'),
        240,
        scrollable: listScrollable,
      );
      expect(find.text('PulseDB'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Save & continue'),
        240,
        scrollable: listScrollable,
      );
      expect(find.text('Save & continue'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Remove, simulate upload, and simulate error transitions work', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: VoxoraTheme.dark(),
          home: const ResumeUploadScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Remove active resume -> empty dropzone state.
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Upload PDF or DOCX resume'), findsOneWidget);
    expect(find.text('Select PDF (Simulated)'), findsOneWidget);

    // Simulate upload -> restores parsed Ready state with v2 file name.
    await tester.tap(find.text('Select PDF (Simulated)'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Analyzing resume'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(find.text('Sample_Resume_v2.pdf'), findsOneWidget);

    // Simulate parse error -> error state -> reload recovers.
    await tester.scrollUntilVisible(
      find.text('Simulate parse error'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simulate parse error'));
    await tester.pumpAndSettle();
    expect(find.text('Resume parse failed'), findsOneWidget);

    await tester.tap(find.text('Reload active resume'));
    await tester.pumpAndSettle();
    expect(find.text('Sample_Resume_v2.pdf'), findsOneWidget);
  });
}
