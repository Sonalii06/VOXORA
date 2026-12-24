import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mock/mock_services.dart';
import '../services/interview_models.dart';

/// Async session records shared by History, Performance, and quick search.
final sessionRecordsProvider =
    AsyncNotifierProvider<
      SessionHistoryController,
      List<InterviewSessionRecord>
    >(SessionHistoryController.new, retry: (retryCount, error) => null);

/// Synchronous view of [sessionRecordsProvider]; empty until records load.
final sessionHistoryProvider = Provider<List<InterviewSessionRecord>>(
  (ref) => ref.watch(sessionRecordsProvider).value ?? const [],
);

/// Looks up one recorded session; the data is `null` when the id is unknown.
final sessionByIdProvider =
    Provider.family<AsyncValue<InterviewSessionRecord?>, String>((
      ref,
      sessionId,
    ) {
      return ref.watch(sessionRecordsProvider).whenData((sessions) {
        for (final session in sessions) {
          if (session.id == sessionId) return session;
        }
        return null;
      });
    });

/// Loads session records and republishes them whenever one is saved.
class SessionHistoryController
    extends AsyncNotifier<List<InterviewSessionRecord>> {
  @override
  Future<List<InterviewSessionRecord>> build() =>
      ref.watch(sessionHistoryRepositoryProvider).fetchSessions();

  /// Persists [session] and refreshes every screen derived from history.
  ///
  /// Intended for the live interview flow once a session is finalized.
  Future<void> saveSession(InterviewSessionRecord session) async {
    final repository = ref.read(sessionHistoryRepositoryProvider);
    await repository.saveSession(session);
    await refresh();
  }

  /// Permanently deletes a session and updates every screen derived from it.
  Future<void> deleteSession(String id) async {
    await ref.read(sessionHistoryRepositoryProvider).deleteSession(id);
    await refresh();
  }

  /// Reloads records after they changed elsewhere, such as on the server.
  Future<void> refresh() async {
    final sessions = await ref
        .read(sessionHistoryRepositoryProvider)
        .fetchSessions();
    if (ref.mounted) state = AsyncData(sessions);
  }
}
