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
    final service = DeviceVoiceService();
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
