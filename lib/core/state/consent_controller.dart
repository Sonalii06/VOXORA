import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mock/mock_services.dart';
import 'auth_controller.dart';

/// Whether the user agreed to microphone use and AI processing on this
/// device. Asked once, before the first interview or practice question.
final consentProvider = AsyncNotifierProvider<ConsentController, bool>(
  ConsentController.new,
  retry: (retryCount, error) => null,
);

class ConsentController extends AsyncNotifier<bool> {
  /// Raise when the terms change in a way that needs fresh agreement.
  static const int version = 1;

  String get _key =>
      'voxora.consent.v$version.${ref.read(currentUserIdProvider) ?? 'local'}';

  @override
  Future<bool> build() async {
    ref.watch(currentUserIdProvider);
    return await ref.watch(keyValueStoreProvider).read(_key) != null;
  }

  Future<void> agree() async {
    state = const AsyncData(true);
    try {
      await ref
          .read(keyValueStoreProvider)
          .write(_key, DateTime.now().toUtc().toIso8601String());
    } catch (_) {
      // Worst case, the question is asked once more next time.
    }
  }
}
