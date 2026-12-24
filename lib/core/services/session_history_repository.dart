import 'interview_models.dart';

/// Contract for reading and recording interview sessions.
///
/// History and analytics derive everything from this source, so a live
/// backend can replace the sample data without touching presentation code.
abstract interface class SessionHistoryRepository {
  /// Whether records are bundled sample data rather than real user sessions.
  bool get isDemo;

  Future<List<InterviewSessionRecord>> fetchSessions();

  /// Adds [session], replacing any existing record with the same id.
  Future<void> saveSession(InterviewSessionRecord session);

  /// Permanently deletes a session with its answers and evaluation.
  Future<void> deleteSession(String id);
}
