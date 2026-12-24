import 'interview_models.dart';

/// How an answer was given.
enum AnswerMode { voice, text, skipped }

/// A question put to the candidate.
class InterviewQuestion {
  const InterviewQuestion({
    required this.id,
    required this.position,
    required this.text,
    this.isFollowUp = false,
    this.hint = '',
  });

  final String id;
  final int position;
  final String text;
  final bool isFollowUp;
  final String hint;
}

/// The candidate's response to one question.
class InterviewAnswer {
  const InterviewAnswer({
    required this.text,
    required this.mode,
    required this.duration,
  });

  const InterviewAnswer.skipped({this.duration = Duration.zero})
    : text = '',
      mode = AnswerMode.skipped;

  final String text;
  final AnswerMode mode;
  final Duration duration;
}

/// Everything stored so far for one interview.
class InterviewProgress {
  const InterviewProgress({
    required this.sessionId,
    required this.configuration,
    required this.questions,
    required this.answers,
    this.isOpen = true,
  });

  final String sessionId;
  final SessionConfiguration configuration;
  final List<InterviewQuestion> questions;

  /// Answers by question id.
  final Map<String, InterviewAnswer> answers;

  /// `false` once the interview has been finished or discarded.
  final bool isOpen;

  /// The first unanswered question, or `null` when there is none left.
  InterviewQuestion? get currentQuestion {
    if (!isOpen) return null;
    for (final question in questions) {
      if (!answers.containsKey(question.id)) return question;
    }
    return null;
  }

  Duration get answeredDuration => answers.values.fold(
    Duration.zero,
    (total, answer) => total + answer.duration,
  );
}

/// A failure that can be shown to the user.
class InterviewException implements Exception {
  const InterviewException(
    this.message, {
    this.code = '',
    this.canRetry = true,
  });

  final String message;
  final String code;
  final bool canRetry;

  @override
  String toString() => 'InterviewException($code): $message';
}

/// Contract for AI interview orchestration.
///
/// UI code interacts solely with this interface so the AI provider can be
/// replaced without changing presentation code. Implementations store every
/// answer before producing the next question, and every call may be repeated
/// safely after a failure. Failures are thrown as [InterviewException].
abstract interface class InterviewEngine {
  /// Whether questions are fixed practice prompts without real evaluation.
  bool get isDemo;

  /// Starts an interview. Reusing [requestId] returns the same session.
  Future<InterviewProgress> start(
    SessionConfiguration configuration, {
    required String requestId,
  });

  /// Reloads an interrupted interview.
  Future<InterviewProgress> resume(String sessionId);

  Future<InterviewProgress> submitAnswer({
    required String sessionId,
    required String questionId,
    required InterviewAnswer answer,
  });

  /// Closes the interview and evaluates it. When this throws, the answers are
  /// already saved and calling it again retries only the evaluation.
  Future<void> finish({required String sessionId, required Duration elapsed});

  /// Discards an unfinished interview.
  Future<void> abandon(String sessionId);
}
