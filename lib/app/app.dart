import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/voxora_theme.dart';
import 'config/app_constants.dart';
import 'router/app_router.dart';

/// Root widget wiring Riverpod, [GoRouter], and the canonical VOXORA dark theme.
class VoxoraApp extends ConsumerWidget {
  const VoxoraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: VoxoraTheme.dark(),
      darkTheme: VoxoraTheme.dark(),
      themeMode: ThemeMode.dark,
      routerConfig: router,
    );
  }
}
