import 'interview_models.dart';

/// Contract for AI interview orchestration.
///
/// UI code interacts solely with this interface so the mock implementation
/// can be replaced by a live backend service without changing presentation code.
abstract interface class InterviewEngine {
  /// Prepares the opening interviewer prompt for the given [configuration].
  Future<TranscriptTurn> startSession(SessionConfiguration configuration);

  /// Submits a candidate response and returns the next interviewer turn,
  /// or `null` when the session has reached its final question.
  Future<TranscriptTurn?> submitResponse({
    required SessionConfiguration configuration,
    required int turnIndex,
    required String candidateResponse,
  });

  /// Generates a structured evaluation report for a completed session.
  Future<InterviewSessionRecord> finalizeSession({
    required SessionConfiguration configuration,
    required List<TranscriptTurn> transcript,
    required Duration elapsed,
  });
}
