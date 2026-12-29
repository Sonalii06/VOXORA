import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'app/app.dart';
import 'core/backend/backend_config.dart';
import 'core/backend/backend_overrides.dart';
import 'core/mock/mock_services.dart';
import 'core/services/device_voice_service.dart';
import 'core/services/shared_preferences_store.dart';
import 'core/state/screen_awake.dart';
import 'core/theme/voxora_colors.dart';
import 'core/state/app_settings_controller.dart';
import 'core/theme/voxora_theme.dart';
import 'core/widgets/voxora_empty_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: VoxoraColors.sidebar,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  if (!BackendConfig.isConfigured && !BackendConfig.allowsDemo) {
    runApp(const _MissingSettingsApp());
    return;
  }

  runApp(
    ProviderScope(
      overrides: [..._platformOverrides(), ...await _backendOverrides()],
      child: const VoxoraApp(),
    ),
  );
}

/// Services that need a real device or browser.
List<Override> _platformOverrides() => [
  keyValueStoreProvider.overrideWithValue(SharedPreferencesStore()),
  voiceServiceProvider.overrideWith((ref) {
    final service = DeviceVoiceService(
      output: PluginSpeechOutput(
        rate: () {
          final settings = ref.read(currentAppSettingsProvider);
          return settings.readsAloud ? settings.speechRate.factor : null;
        },
      ),
    );
    ref.onDispose(service.dispose);
    return service;
  }),
  keepScreenAwakeProvider.overrideWithValue((enabled) async {
    try {
      await WakelockPlus.toggle(enable: enabled);
    } catch (error) {
      debugPrint('Could not keep the screen on: $error');
    }
  }),
];

/// Accounts, storage, and AI. Empty in demo mode.
Future<List<Override>> _backendOverrides() async {
  if (!BackendConfig.isConfigured) return const [];
  await Supabase.initialize(
    url: BackendConfig.supabaseUrl,
    publishableKey: BackendConfig.supabaseKey,
  );
  return backendOverrides(Supabase.instance.client);
}

/// Shown by a release build made without server settings, rather than quietly
/// passing sample data off as the real app.
class _MissingSettingsApp extends StatelessWidget {
  const _MissingSettingsApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: VoxoraTheme.dark(),
    home: const Scaffold(
      body: VoxoraEmptyState(
        icon: LucideIcons.serverOff,
        title: 'This build is not connected',
        message:
            'It was made without the server settings. Build it again with '
            '--dart-define-from-file=config/voxora.json.',
      ),
    ),
  );
}
