import 'package:flutter/foundation.dart';

import 'interview_engine.dart';
import 'interview_models.dart';

/// One practice question and, once answered, its marking.
@immutable
class PracticeAttempt {
  const PracticeAttempt({
    required this.id,
    required this.topic,
    required this.difficulty,
    required this.question,
    required this.createdAt,
    this.hint = '',
    this.answer = '',
    this.score,
    this.feedback = '',
    this.strongerAnswer = '',
    this.missingConcepts = const [],
  });

  /// Lowest score counted as a correct answer; matches "adequate" in the
  /// marking scale.
  static const int passMark = 60;

  final String id;
  final String topic;
  final InterviewDifficulty difficulty;
  final String question;
  final DateTime createdAt;
  final String hint;
  final String answer;

  /// `null` until the answer has been marked.
  final int? score;
  final String feedback;
  final String strongerAnswer;
  final List<String> missingConcepts;

  bool get isMarked => score != null;
  bool get isCorrect => (score ?? 0) >= passMark;
}

/// Progress on one topic across marked answers.
@immutable
class TopicMastery {
  const TopicMastery({
    required this.topic,
    required this.answered,
    required this.correct,
    required this.average,
  });

  final String topic;
  final int answered;
  final int correct;

  /// Mean score of the latest [_window] answers, so progress shows.
  final int average;

  static const int _window = 10;

  /// Most practised topics first. [attempts] must be newest first.
  static List<TopicMastery> from(Iterable<PracticeAttempt> attempts) {
    final byTopic = <String, List<PracticeAttempt>>{};
    for (final attempt in attempts.where((a) => a.isMarked)) {
      byTopic.putIfAbsent(attempt.topic, () => []).add(attempt);
    }
    return [
      for (final MapEntry(key: topic, value: marked) in byTopic.entries)
        TopicMastery(
          topic: topic,
          answered: marked.length,
          correct: marked.where((a) => a.isCorrect).length,
          average: _mean(marked.take(_window).map((a) => a.score!)),
        ),
    ]..sort((a, b) => b.answered.compareTo(a.answered));
  }

  static int _mean(Iterable<int> scores) =>
      (scores.reduce((a, b) => a + b) / scores.length).round();
}

/// Contract for single practice questions with instant marking.
///
/// Methods throw [InterviewException] with a message that is safe to show.
abstract interface class PracticeRepository {
  /// `false` without a server, because nothing could mark an answer.
  bool get isAvailable;

  /// Newest first.
  Future<List<PracticeAttempt>> fetchAttempts();

  /// Repeating a call with the same [requestId] returns the same question.
  Future<PracticeAttempt> nextQuestion({
    required String requestId,
    required String topic,
    required InterviewDifficulty difficulty,
  });

  /// Sets the same question again as a new attempt.
  Future<PracticeAttempt> retry({
    required String requestId,
    required String attemptId,
  });

  Future<PracticeAttempt> submit({
    required String attemptId,
    required String answer,
  });

  Future<void> clearHistory();
}

/// [PracticeRepository] used without a server.
class UnavailablePracticeRepository implements PracticeRepository {
  const UnavailablePracticeRepository();

  static const InterviewException _unavailable = InterviewException(
    'Practice needs the VOXORA server.',
    code: 'unavailable',
    canRetry: false,
  );

  @override
  bool get isAvailable => false;

  @override
  Future<List<PracticeAttempt>> fetchAttempts() async => const [];

  @override
  Future<PracticeAttempt> nextQuestion({
    required String requestId,
    required String topic,
    required InterviewDifficulty difficulty,
  }) => Future.error(_unavailable);

  @override
  Future<PracticeAttempt> retry({
    required String requestId,
    required String attemptId,
  }) => Future.error(_unavailable);

  @override
  Future<PracticeAttempt> submit({
    required String attemptId,
    required String answer,
  }) => Future.error(_unavailable);

  @override
  Future<void> clearHistory() async {}
}
