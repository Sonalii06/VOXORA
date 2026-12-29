import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../mock/mock_services.dart';
import '../state/auth_controller.dart';
import 'supabase_auth_repository.dart';
import 'supabase_repositories.dart';
import 'voxora_api.dart';
import '../../core/services/data_export.dart';

/// Replaces every demo service with its real, account-backed version.
List<Override> backendOverrides(SupabaseClient client) {
  final api = VoxoraApi.supabase(client);
  return [
    authRepositoryProvider.overrideWithValue(
      SupabaseAuthRepository(client.auth, api),
    ),
    interviewEngineProvider.overrideWithValue(RemoteInterviewEngine(api)),
    sessionHistoryRepositoryProvider.overrideWith((ref) {
      ref.watch(currentUserIdProvider);
      return SupabaseSessionHistoryRepository(client);
    }),
    profileRepositoryProvider.overrideWith(
      (ref) => SupabaseProfileRepository(
        client,
        ref.watch(currentUserIdProvider) ?? '',
      ),
    ),
    resumeRepositoryProvider.overrideWith(
      (ref) => SupabaseResumeRepository(
        client,
        api,
        ref.watch(currentUserIdProvider) ?? '',
      ),
    ),
    repositoryAnalysisRepositoryProvider.overrideWith((ref) {
      ref.watch(currentUserIdProvider);
      return SupabaseRepositoryAnalysisRepository(client, api);
    }),
    practiceRepositoryProvider.overrideWith(
      (ref) => SupabasePracticeRepository(
        client,
        api,
        ref.watch(currentUserIdProvider) ?? '',
      ),
    ),
    accountDataReaderProvider.overrideWithValue(() => readAccountData(client)),
    dashboardRepositoryProvider.overrideWith(
      (ref) => BackendDashboardRepository(ref.watch(resumeRepositoryProvider)),
    ),
  ];
}
