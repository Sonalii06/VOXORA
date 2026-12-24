import 'package:material_ui/material_ui.dart';

import '../../../../app/config/app_constants.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';

/// VOXORA wordmark with its accent dot.
class VoxoraWordmark extends StatelessWidget {
  const VoxoraWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: VoxoraColors.primary,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: VoxoraSpacing.xs),
        Text(
          AppConstants.appName,
          style: VoxoraTypography.titleMedium.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }
}

/// Centered, scrollable frame for account forms.
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VoxoraColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(VoxoraSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const VoxoraWordmark(),
                  const SizedBox(height: VoxoraSpacing.xxl),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
