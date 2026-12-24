import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/services/settings_repository.dart';
import '../core/state/app_settings_controller.dart';
import '../core/theme/voxora_theme.dart';
import 'config/app_constants.dart';
import 'router/app_router.dart';

/// Root widget wiring Riverpod, [GoRouter], and the canonical VOXORA dark theme.
class VoxoraApp extends ConsumerWidget {
  const VoxoraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final settings = ref.watch(currentAppSettingsProvider);
    final theme = VoxoraTheme.dark(reduceMotion: settings.reduceMotion);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: theme,
      darkTheme: theme,
      themeMode: ThemeMode.dark,
      routerConfig: router,
      builder: (context, child) => _DisplayPreferences(
        settings: settings,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}

/// Applies text size and motion preferences on top of the system settings.
class _DisplayPreferences extends StatelessWidget {
  const _DisplayPreferences({required this.settings, required this.child});

  final AppSettings settings;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final scale = settings.textSize.scale;
    const referenceSize = 14.0;
    final textScaler = scale == 1
        ? media.textScaler
        : TextScaler.linear(
            media.textScaler.scale(referenceSize) / referenceSize * scale,
          );

    return MediaQuery(
      data: media.copyWith(
        textScaler: textScaler,
        disableAnimations: media.disableAnimations || settings.reduceMotion,
      ),
      child: child,
    );
  }
}
