import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mock/mock_services.dart';
import '../services/auth_repository.dart';

/// Current sign-in state, kept up to date by the active [AuthRepository].
final authSessionProvider = NotifierProvider<AuthController, AuthSession>(
  AuthController.new,
);

/// Id of the signed-in user. Data providers watch this so that switching
/// account can never show the previous user's records.
final currentUserIdProvider = Provider<String?>(
  (ref) => ref.watch(authSessionProvider).user?.id,
);

class AuthController extends Notifier<AuthSession> {
  @override
  AuthSession build() {
    final repository = ref.watch(authRepositoryProvider);
    final subscription = repository.changes.listen((session) {
      if (state != session) state = session;
    });
    ref.onDispose(subscription.cancel);
    return repository.current;
  }

  /// Re-reads the session after a change that emits no event.
  void sync() => state = ref.read(authRepositoryProvider).current;
}
