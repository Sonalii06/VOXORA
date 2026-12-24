import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/mock/mock_services.dart';
import '../../../core/state/auth_controller.dart';

/// Whether this user already saw the first-run setup on this device.
final onboardingSeenProvider =
    AsyncNotifierProvider<OnboardingController, bool>(
      OnboardingController.new,
      retry: (retryCount, error) => null,
    );

class OnboardingController extends AsyncNotifier<bool> {
  String get _key =>
      'voxora.onboarding.${ref.read(currentUserIdProvider) ?? 'local'}';

  @override
  Future<bool> build() async {
    ref.watch(currentUserIdProvider);
    return await ref.watch(keyValueStoreProvider).read(_key) != null;
  }

  Future<void> markSeen() async {
    state = const AsyncData(true);
    try {
      await ref.read(keyValueStoreProvider).write(_key, 'seen');
    } catch (_) {
      // Worst case, setup is offered once more next time.
    }
  }
}
