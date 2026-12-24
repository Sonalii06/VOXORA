import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/services/session_history_repository.dart';

/// Builds a minimal session so each test states only the fields it checks.
InterviewSessionRecord buildSession({
  required String id,
  InterviewMode mode = InterviewMode.viva,
  String topic = 'Operating Systems',
  DateTime? completedAt,
  int? score = 80,
  int questionsAnswered = 6,
  int totalQuestions = 6,
  Duration duration = const Duration(minutes: 10),
  List<RubricCriterion> rubric = const [],
  List<String> strengths = const [],
  List<String> improvements = const [],
}) {
  return InterviewSessionRecord(
    id: id,
    mode: mode,
    topic: topic,
    difficulty: InterviewDifficulty.intermediate,
    completedAt: completedAt ?? DateTime(2026, 12, 21, 10),
    duration: duration,
    overallScore: score,
    stage: score == null
        ? SessionStage.awaitingEvaluation
        : SessionStage.evaluated,
    questionsAnswered: questionsAnswered,
    totalQuestions: totalQuestions,
    summary: '',
    strengths: strengths,
    improvements: improvements,
    rubric: rubric,
    transcript: const [],
  );
}

RubricCriterion criterion(String label, int score) =>
    RubricCriterion(label: label, score: score, summary: '');

/// Fails until [isFailing] is cleared, for error and retry coverage.
class FlakySessionRepository implements SessionHistoryRepository {
  bool isFailing = true;

  @override
  bool get isDemo => false;

  @override
  Future<List<InterviewSessionRecord>> fetchSessions() async {
    if (isFailing) throw Exception('Network unavailable');
    return [buildSession(id: 'VX-1')];
  }

  @override
  Future<void> saveSession(InterviewSessionRecord session) async {}

  @override
  Future<void> deleteSession(String id) async {}
}
