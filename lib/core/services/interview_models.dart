/// Supported interview session modes.
enum InterviewMode {
  viva('Mock Viva', 'Viva'),
  technical('Technical Interview', 'Technical'),
  placement('Placement Interview', 'Placement'),
  projectDefence('Project Defence', 'Defence');

  const InterviewMode(this.title, this.label);

  final String title;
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
    this.followUpProbing = true,
    this.pressureMode = false,
    this.useResumeContext = true,
    this.allowHints = false,
    this.resumeId,
    this.repositoryId,
  });

  final InterviewMode mode;
  final String topic;
  final InterviewDifficulty difficulty;
  final int targetQuestions;
  final Duration targetDuration;
  final bool followUpProbing;
  final bool pressureMode;
  final bool useResumeContext;
  final bool allowHints;

  /// Analysed resume and repository the questions may draw on, if any.
  final String? resumeId;
  final String? repositoryId;

  SessionConfiguration copyWith({
    InterviewMode? mode,
    String? topic,
    InterviewDifficulty? difficulty,
    int? targetQuestions,
    Duration? targetDuration,
    bool? followUpProbing,
    bool? pressureMode,
    bool? useResumeContext,
    bool? allowHints,
    String? resumeId,
    String? repositoryId,
  }) {
    return SessionConfiguration(
      mode: mode ?? this.mode,
      topic: topic ?? this.topic,
      difficulty: difficulty ?? this.difficulty,
      targetQuestions: targetQuestions ?? this.targetQuestions,
      targetDuration: targetDuration ?? this.targetDuration,
      followUpProbing: followUpProbing ?? this.followUpProbing,
      pressureMode: pressureMode ?? this.pressureMode,
      useResumeContext: useResumeContext ?? this.useResumeContext,
      allowHints: allowHints ?? this.allowHints,
      resumeId: resumeId ?? this.resumeId,
      repositoryId: repositoryId ?? this.repositoryId,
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

/// How far a stored session has progressed.
enum SessionStage { inProgress, awaitingEvaluation, evaluated }

/// User-facing state of a stored session.
enum SessionStatus {
  completed('Completed'),
  partial('Partial'),
  inProgress('In progress'),
  notScored('Not scored');

  const SessionStatus(this.label);

  final String label;
}

/// One question with the candidate's answer and any per-answer evaluation.
class AnswerReview {
  const AnswerReview({
    required this.question,
    required this.answer,
    this.isFollowUp = false,
    this.score,
    this.feedback = '',
    this.strongerAnswer = '',
    this.missingConcepts = const [],
  });

  final String question;

  /// `null` when the question was skipped or never answered.
  final String? answer;
  final bool isFollowUp;

  /// `null` when this answer was not evaluated.
  final int? score;
  final String feedback;
  final String strongerAnswer;

  /// Ideas a full answer needed but this one left out.
  final List<String> missingConcepts;
}

/// Stored record representing a viva or placement session.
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
    this.stage = SessionStage.evaluated,
    this.answers = const [],
  });

  final String id;
  final InterviewMode mode;
  final String topic;
  final InterviewDifficulty difficulty;
  final DateTime completedAt;
  final Duration duration;

  /// `null` until the session has been evaluated. Never estimated.
  final int? overallScore;
  final int questionsAnswered;
  final int totalQuestions;
  final String summary;
  final List<String> strengths;
  final List<String> improvements;
  final List<RubricCriterion> rubric;
  final List<TranscriptTurn> transcript;
  final SessionStage stage;
  final List<AnswerReview> answers;

  bool get isScored => stage == SessionStage.evaluated && overallScore != null;

  /// Derived from the stage and question counts, not stored separately.
  SessionStatus get status {
    if (stage == SessionStage.inProgress) return SessionStatus.inProgress;
    if (!isScored) return SessionStatus.notScored;
    return questionsAnswered >= totalQuestions
        ? SessionStatus.completed
        : SessionStatus.partial;
  }
}

/// Parsing status for an uploaded candidate resume.
enum ResumeStatus {
  notUploaded('Not uploaded'),
  processing('Parsing'),
  ready('Ready'),
  needsReview('Needs review');

  const ResumeStatus(this.label);

  final String label;
}

/// Metadata for the candidate's active resume document.
class ResumeProfile {
  const ResumeProfile({
    required this.fileName,
    required this.status,
    required this.updatedAt,
    required this.fileSizeKb,
    required this.skillsDetected,
    required this.projectsDetected,
    this.roleTarget,
    this.isSample = false,
    this.id,
  });

  /// Server id, or `null` for local sample content.
  final String? id;
  final String fileName;
  final ResumeStatus status;
  final DateTime updatedAt;
  final int fileSizeKb;
  final int skillsDetected;
  final int projectsDetected;
  final String? roleTarget;

  /// Whether this is bundled demo content rather than the user's document.
  final bool isSample;
}

/// A single point on the readiness trend chart.
class ReadinessTrendPoint {
  const ReadinessTrendPoint({
    required this.label,
    required this.score,
    required this.sessionId,
  });

  final String label;
  final int score;
  final String sessionId;
}

/// Lightweight notification item shown in the top-bar notifications sheet.
class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.timeAgo,
    this.unread = false,
    this.isSample = false,
  });

  final String id;
  final String title;
  final String body;
  final String timeAgo;
  final bool unread;

  /// Whether this is demo content rather than a real event.
  final bool isSample;
}

/// Candidate context for the Main Dashboard (Overview) screen.
///
/// Session metrics are deliberately absent: they are derived from session
/// records so Overview, History, and Performance cannot disagree. Identity
/// comes only from the saved profile.
class DashboardSnapshot {
  const DashboardSnapshot({this.resume, this.notifications = const []});

  final ResumeProfile? resume;
  final List<AppNotificationItem> notifications;
}
