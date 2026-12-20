/// Supported interview session modes.
enum InterviewMode {
  viva('Viva'),
  placement('Placement');

  const InterviewMode(this.label);

  final String label;
}

/// Supported difficulty levels for session configuration.
enum InterviewDifficulty {
  foundational('Foundational'),
  intermediate('Intermediate'),
  rigorous('Rigorous');

  const InterviewDifficulty(this.label);

  final String label;
}

/// Turn-taking state of the voice interview pipeline.
enum VoicePhase {
  idle('Ready'),
  aiSpeaking('AI Speaking'),
  listening('Listening'),
  processing('Processing'),
  paused('Paused'),
  completed('Completed');

  const VoicePhase(this.label);

  final String label;
}

/// Speaker identity for a single transcript turn.
enum TranscriptSpeaker {
  interviewer('VOXORA'),
  candidate('You');

  const TranscriptSpeaker(this.label);

  final String label;
}

/// Configuration selected before starting a mock session.
class SessionConfiguration {
  const SessionConfiguration({
    required this.mode,
    required this.topic,
    required this.difficulty,
    required this.targetQuestions,
    required this.targetDuration,
  });

  final InterviewMode mode;
  final String topic;
  final InterviewDifficulty difficulty;
  final int targetQuestions;
  final Duration targetDuration;

  SessionConfiguration copyWith({
    InterviewMode? mode,
    String? topic,
    InterviewDifficulty? difficulty,
    int? targetQuestions,
    Duration? targetDuration,
  }) {
    return SessionConfiguration(
      mode: mode ?? this.mode,
      topic: topic ?? this.topic,
      difficulty: difficulty ?? this.difficulty,
      targetQuestions: targetQuestions ?? this.targetQuestions,
      targetDuration: targetDuration ?? this.targetDuration,
    );
  }
}

/// A single question or answer turn inside an interview session.
class TranscriptTurn {
  const TranscriptTurn({
    required this.id,
    required this.speaker,
    required this.text,
    required this.timestamp,
    this.note,
  });

  final String id;
  final TranscriptSpeaker speaker;
  final String text;
  final Duration timestamp;
  final String? note;
}

/// Evaluation score for a single rubric dimension.
class RubricCriterion {
  const RubricCriterion({
    required this.label,
    required this.score,
    required this.summary,
  });

  final String label;
  final int score;
  final String summary;
}

/// Technical telemetry snapshot shown in monospace UI elements.
class VoiceTelemetry {
  const VoiceTelemetry({
    required this.elapsed,
    required this.currentTurn,
    required this.totalTurns,
    required this.latencyMs,
    required this.wordsPerMinute,
  });

  final Duration elapsed;
  final int currentTurn;
  final int totalTurns;
  final int latencyMs;
  final int wordsPerMinute;
}

/// Stored record representing a completed viva or placement session.
class InterviewSessionRecord {
  const InterviewSessionRecord({
    required this.id,
    required this.mode,
    required this.topic,
    required this.difficulty,
    required this.completedAt,
    required this.duration,
    required this.overallScore,
    required this.questionsAnswered,
    required this.totalQuestions,
    required this.summary,
    required this.strengths,
    required this.improvements,
    required this.rubric,
    required this.transcript,
  });

  final String id;
  final InterviewMode mode;
  final String topic;
  final InterviewDifficulty difficulty;
  final DateTime completedAt;
  final Duration duration;
  final int overallScore;
  final int questionsAnswered;
  final int totalQuestions;
  final String summary;
  final List<String> strengths;
  final List<String> improvements;
  final List<RubricCriterion> rubric;
  final List<TranscriptTurn> transcript;
}
