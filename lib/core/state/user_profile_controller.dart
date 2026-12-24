import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mock/mock_services.dart';
import '../services/profile_repository.dart';

/// The candidate's saved profile, shared by the shell, dashboard, and Profile.
final userProfileProvider =
    AsyncNotifierProvider<UserProfileController, UserProfile>(
      UserProfileController.new,
      retry: (retryCount, error) => null,
    );

/// Loads and stores the candidate's profile.
///
/// Write failures are rethrown so the calling screen can keep the user's input
/// and report the problem; state only changes after a successful write.
class UserProfileController extends AsyncNotifier<UserProfile> {
  @override
  Future<UserProfile> build() =>
      ref.watch(profileRepositoryProvider).loadProfile();

  Future<void> save(UserProfile profile) async {
    await ref.read(profileRepositoryProvider).saveProfile(profile);
    if (ref.mounted) state = AsyncData(profile);
  }

  Future<void> clear() async {
    await ref.read(profileRepositoryProvider).clearProfile();
    if (ref.mounted) state = const AsyncData(UserProfile());
  }
}
