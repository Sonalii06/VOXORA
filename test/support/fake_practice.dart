import 'package:voxora/core/services/interview_engine.dart';
import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/services/practice_repository.dart';

/// In-memory practice that marks every answer with [score].
class FakePractice implements PracticeRepository {
  final List<PracticeAttempt> attempts = [];
  final List<String> requestIds = [];
  int score = 80;
  bool fails = false;

  PracticeAttempt _add(
    String requestId,
    String topic,
    InterviewDifficulty difficulty,
    String question,
  ) {
    requestIds.add(requestId);
    if (fails) throw const InterviewException('No connection.');
    final attempt = PracticeAttempt(
      id: 'a${attempts.length + 1}',
      topic: topic,
      difficulty: difficulty,
      question: question,
      createdAt: DateTime(2026, 12, 29),
    );
    attempts.insert(0, attempt);
    return attempt;
  }

  @override
  bool get isAvailable => true;

  @override
  Future<List<PracticeAttempt>> fetchAttempts() async => List.of(attempts);

  @override
  Future<PracticeAttempt> nextQuestion({
    required String requestId,
    required String topic,
    required InterviewDifficulty difficulty,
  }) async => _add(
    requestId,
    topic,
    difficulty,
    'What happens to the TLB on a context switch?',
  );

  @override
  Future<PracticeAttempt> retry({
    required String requestId,
    required String attemptId,
  }) async {
    final old = attempts.firstWhere((a) => a.id == attemptId);
    return _add(requestId, old.topic, old.difficulty, old.question);
  }

  @override
  Future<PracticeAttempt> submit({
    required String attemptId,
    required String answer,
  }) async {
    if (fails) throw const InterviewException('No connection.');
    final index = attempts.indexWhere((a) => a.id == attemptId);
    final open = attempts[index];
    return attempts[index] = PracticeAttempt(
      id: open.id,
      topic: open.topic,
      difficulty: open.difficulty,
      question: open.question,
      createdAt: open.createdAt,
      answer: answer,
      score: score,
      feedback: 'You covered the flush but not address space tags.',
      strongerAnswer: 'It is flushed, unless entries carry an ASID.',
      missingConcepts: const ['Address space identifiers'],
    );
  }

  @override
  Future<void> clearHistory() async => attempts.clear();
}
