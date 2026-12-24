import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mock/mock_services.dart';
import '../services/settings_repository.dart';

/// Saved application preferences.
final appSettingsProvider =
    AsyncNotifierProvider<AppSettingsController, AppSettings>(
      AppSettingsController.new,
      retry: (retryCount, error) => null,
    );

/// Synchronous settings for app chrome; defaults apply until loading completes.
final currentAppSettingsProvider = Provider<AppSettings>(
  (ref) => ref.watch(appSettingsProvider).value ?? const AppSettings(),
);

/// Starting values for new interview setups.
final interviewDefaultsProvider = Provider<InterviewDefaults>(
  (ref) => ref.watch(currentAppSettingsProvider).interviewDefaults,
);

/// Applies preference changes immediately and rolls back if saving fails.
class AppSettingsController extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() =>
      ref.watch(settingsRepositoryProvider).loadSettings();

  Future<void> save(AppSettings next) async {
    final previous = state.value ?? const AppSettings();
    state = AsyncData(next);
    try {
      await ref.read(settingsRepositoryProvider).saveSettings(next);
    } catch (_) {
      if (ref.mounted && identical(state.value, next)) {
        state = AsyncData(previous);
      }
      rethrow;
    }
  }

  /// Applies [change] to the latest settings, so changes made in quick
  /// succession build on each other instead of on a stale snapshot.
  Future<void> change(AppSettings Function(AppSettings current) change) =>
      save(change(state.value ?? const AppSettings()));

  Future<void> reset() => save(const AppSettings());
}
