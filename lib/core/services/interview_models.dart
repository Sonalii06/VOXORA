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
  });

  final String fileName;
  final ResumeStatus status;
  final DateTime updatedAt;
  final int fileSizeKb;
  final int skillsDetected;
  final int projectsDetected;
  final String? roleTarget;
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
  });

  final String id;
  final String title;
  final String body;
  final String timeAgo;
  final bool unread;
}

/// Aggregated data powering the Main Dashboard (Overview) screen.
class DashboardSnapshot {
  const DashboardSnapshot({
    required this.candidateFirstName,
    required this.candidateFullName,
    required this.candidateInitials,
    required this.totalInterviews,
    required this.averageReadiness,
    required this.totalPracticeDuration,
    required this.readinessDelta,
    required this.recentSessions,
    required this.trendPoints,
    this.resume,
    this.notifications = const [],
  });

  final String candidateFirstName;
  final String candidateFullName;
  final String candidateInitials;
  final int totalInterviews;
  final int averageReadiness;
  final Duration totalPracticeDuration;
  final int readinessDelta;
  final List<InterviewSessionRecord> recentSessions;
  final List<ReadinessTrendPoint> trendPoints;
  final ResumeProfile? resume;
  final List<AppNotificationItem> notifications;
}
