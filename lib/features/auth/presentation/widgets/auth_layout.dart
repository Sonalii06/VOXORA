import 'package:material_ui/material_ui.dart';

import '../../../../app/config/app_constants.dart';
import '../../../../core/layout/voxora_breakpoints.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/widgets/dots/dot_wave.dart';
import '../../../../core/widgets/voxora_page.dart';
import '../../../../core/widgets/voxora_wordmark.dart';

/// Account form frame: a poster beside the form when wide, a banner above it
/// on phones.
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VoxoraColors.background,
      body: VoxoraPageBody(
        glow: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= VoxoraBreakpoints.expanded;
            final form = Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(VoxoraSpacing.xl),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!isWide) ...const [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: VoxoraWordmark(size: 34),
                        ),
                        SizedBox(height: VoxoraSpacing.lg),
                        DotWaveReveal(height: 72),
                        SizedBox(height: VoxoraSpacing.xxl),
                      ],
                      child,
                    ],
                  ),
                ),
              ),
            );
            if (!isWide) return form;
            return Row(
              children: [
                const Expanded(flex: 6, child: _Poster()),
                Expanded(
                  flex: 5,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: VoxoraColors.surface,
                      border: Border(
                        left: BorderSide(color: VoxoraColors.border),
                      ),
                    ),
                    child: form,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(VoxoraSpacing.xxxl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const VoxoraWordmark(size: 36),
        const DotWaveReveal(height: 200, pitch: 11),
        // A poster keeps its size: larger text settings enlarge the form.
        MediaQuery.withNoTextScaling(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Text(
              AppConstants.tagline,
              style: VoxoraTypography.displayLarge.copyWith(fontSize: 72),
            ),
          ),
        ),
      ],
    ),
  );
}
