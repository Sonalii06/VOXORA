import '../services/interview_models.dart';
import '../services/resume_repository.dart';

/// Realistic sample data used throughout the VOXORA frontend prototype.
abstract final class VoxoraSampleData {
  static const List<String> vivaTopics = [
    'Operating Systems',
    'Database Management Systems',
    'Computer Networks',
    'Object-Oriented Design',
    'Data Structures & Algorithms',
    'Compiler Design',
  ];

  static const List<String> technicalTopics = [
    'Data Structures & Algorithms',
    'System Design Fundamentals',
    'Backend Engineering (SDE-1)',
    'Frontend Engineering (Flutter)',
    'SQL & Query Optimization',
    'Concurrency & Multithreading',
  ];

  static const List<String> placementTopics = [
    'Backend Engineering (SDE-1)',
    'Frontend Engineering (Flutter)',
    'System Design Fundamentals',
    'Behavioral & HR Round',
    'Core CS Rapid Fire',
    'Full-Stack Project Deep Dive',
  ];

  static const List<String> projectDefenceTopics = [
    'Architecture & Trade-offs',
    'Database Schema & Scaling',
    'API Contract & Security',
    'Testing & Reliability Plan',
    'Deployment & Observability',
    'Full Repository Walkthrough',
  ];

  static List<String> topicsForMode(InterviewMode mode) {
    return switch (mode) {
      InterviewMode.viva => vivaTopics,
      InterviewMode.technical => technicalTopics,
      InterviewMode.placement => placementTopics,
      InterviewMode.projectDefence => projectDefenceTopics,
    };
  }

  static final List<InterviewSessionRecord> sessions = [
    InterviewSessionRecord(
      id: 'VX-2041',
      mode: InterviewMode.viva,
      topic: 'Operating Systems',
      difficulty: InterviewDifficulty.intermediate,
      completedAt: DateTime(2026, 12, 19, 17, 45),
      duration: const Duration(minutes: 14, seconds: 20),
      overallScore: 84,
      questionsAnswered: 6,
      totalQuestions: 6,
      summary:
          'Strong conceptual clarity on process scheduling and virtual memory. '
          'Follow-up answers on deadlock recovery could be tightened with concrete examples.',
      strengths: const [
        'Accurately contrasted preemptive and non-preemptive scheduling trade-offs.',
        'Clearly walked through page-fault handling and TLB misses.',
        'Maintained steady pacing with minimal filler phrases.',
      ],
      improvements: const [
        'Quantify thrashing mitigation strategies (working-set window vs. page-fault frequency).',
        'Cite a specific Banker’s Algorithm limitation when questioned on dynamic requests.',
      ],
      rubric: const [
        RubricCriterion(
          label: 'Technical Accuracy',
          score: 88,
          summary: 'Definitions and kernel mechanics were accurate across 5 of 6 turns.',
        ),
        RubricCriterion(
          label: 'Reasoning Depth',
          score: 82,
          summary: 'Handled trade-off follow-ups well; slight gap on recovery costs.',
        ),
        RubricCriterion(
          label: 'Clarity & Structure',
          score: 85,
          summary: 'Answers stayed structured with crisp problem-to-solution framing.',
        ),
        RubricCriterion(
          label: 'Vocal Pacing',
          score: 80,
          summary: 'Consistent cadence around 132 WPM with brief pauses before technical terms.',
        ),
      ],
      transcript: const [
        TranscriptTurn(
          id: 't-1',
          speaker: TranscriptSpeaker.interviewer,
          timestamp: Duration(seconds: 0),
          text:
              'Explain the difference between a process and a thread, focusing on what is shared in memory.',
        ),
        TranscriptTurn(
          id: 't-2',
          speaker: TranscriptSpeaker.candidate,
          timestamp: Duration(seconds: 12),
          text:
              'A process has its own isolated virtual address space, file descriptors, and heap, '
              'whereas threads inside a process share the code, data, and heap segments while keeping '
              'separate stacks and register states.',
          note: 'Accurate and concise distinction.',
        ),
        TranscriptTurn(
          id: 't-3',
          speaker: TranscriptSpeaker.interviewer,
          timestamp: Duration(seconds: 54),
          text:
              'Why is a context switch between threads generally cheaper than between processes?',
        ),
        TranscriptTurn(
          id: 't-4',
          speaker: TranscriptSpeaker.candidate,
          timestamp: Duration(minutes: 1, seconds: 6),
          text:
              'Switching threads avoids changing the page-table base register, so the TLB stays warm '
              'and the OS only saves and restores lightweight thread state like registers and the stack pointer.',
          note: 'Strong mention of TLB preservation.',
        ),
      ],
    ),
    InterviewSessionRecord(
      id: 'VX-2038',
      mode: InterviewMode.placement,
      topic: 'Backend Engineering (SDE-1)',
      difficulty: InterviewDifficulty.rigorous,
      completedAt: DateTime(2026, 12, 17, 20, 10),
      duration: const Duration(minutes: 22, seconds: 5),
      overallScore: 76,
      questionsAnswered: 7,
      totalQuestions: 8,
      summary:
          'Solid API design and SQL indexing fundamentals. Spent too long defending '
          'a single caching strategy before evaluating write-invalidation constraints.',
      strengths: const [
        'Correctly selected composite B-tree column ordering for range queries.',
        'Applied idempotency keys thoughtfully for retry-safe payment endpoints.',
      ],
      improvements: const [
        'State consistency requirements before proposing read-through caches.',
        'Keep initial answers under 90 seconds to leave room for follow-up probing.',
      ],
      rubric: const [
        RubricCriterion(
          label: 'System Design Rigor',
          score: 74,
          summary: 'Covered core components; missed cold-cache stampede handling.',
        ),
        RubricCriterion(
          label: 'Database Reasoning',
          score: 84,
          summary: 'Clear explanation of isolation levels and index selectivity.',
        ),
        RubricCriterion(
          label: 'Clarity & Structure',
          score: 72,
          summary: 'Occasionally circled back to earlier points mid-explanation.',
        ),
        RubricCriterion(
          label: 'Vocal Pacing',
          score: 75,
          summary: 'Slightly rushed during follow-up trade-off questions.',
        ),
      ],
      transcript: const [
        TranscriptTurn(
          id: 't-1',
          speaker: TranscriptSpeaker.interviewer,
          timestamp: Duration(seconds: 0),
          text:
              'How would you guarantee idempotency on a POST endpoint that initiates a charge?',
        ),
        TranscriptTurn(
          id: 't-2',
          speaker: TranscriptSpeaker.candidate,
          timestamp: Duration(seconds: 15),
          text:
              'I would require a client-generated idempotency key stored with a unique constraint alongside '
              'the request hash and final response state, so retries return the stored result instead of double-charging.',
          note: 'Good coverage of unique constraint and payload hash.',
        ),
      ],
    ),
    InterviewSessionRecord(
      id: 'VX-2031',
      mode: InterviewMode.viva,
      topic: 'Database Management Systems',
      difficulty: InterviewDifficulty.foundational,
      completedAt: DateTime(2026, 12, 14, 15, 30),
      duration: const Duration(minutes: 10, seconds: 45),
      overallScore: 91,
      questionsAnswered: 5,
      totalQuestions: 5,
      summary:
          'Confident viva performance covering normalization, ACID guarantees, and '
          'transaction serializability with crisp examples.',
      strengths: const [
        'Cleanly walked through 1NF to BCNF anomalies using a single schema example.',
        'Distinguished conflict serializability from view serializability accurately.',
      ],
      improvements: const [
        'Briefly mention MVCC snapshot visibility when discussing repeatable reads.',
      ],
      rubric: const [
        RubricCriterion(
          label: 'Technical Accuracy',
          score: 94,
          summary: 'No factual errors across all five questions.',
        ),
        RubricCriterion(
          label: 'Reasoning Depth',
          score: 88,
          summary: 'Used clear dependency graphs to justify decomposition choices.',
        ),
        RubricCriterion(
          label: 'Clarity & Structure',
          score: 92,
          summary: 'Direct, well-organized answers with strong technical terminology.',
        ),
        RubricCriterion(
          label: 'Vocal Pacing',
          score: 90,
          summary: 'Calm, deliberate delivery throughout.',
        ),
      ],
      transcript: const [
        TranscriptTurn(
          id: 't-1',
          speaker: TranscriptSpeaker.interviewer,
          timestamp: Duration(seconds: 0),
          text: 'What distinguishes BCNF from Third Normal Form?',
        ),
        TranscriptTurn(
          id: 't-2',
          speaker: TranscriptSpeaker.candidate,
          timestamp: Duration(seconds: 9),
          text:
              'In 3NF, a non-trivial functional dependency X to A is allowed if A is a prime attribute. '
              'BCNF tightens this by requiring X to be a superkey for every non-trivial dependency.',
          note: 'Textbook-accurate answer.',
        ),
      ],
    ),
  ];

  static final ResumeProfile activeResume = ResumeProfile(
    fileName: 'Alex_Rivera_Resume_2026.pdf',
    status: ResumeStatus.ready,
    updatedAt: DateTime(2026, 12, 18, 21, 15),
    fileSizeKb: 284,
    skillsDetected: 18,
    projectsDetected: 4,
    roleTarget: 'SDE-1 / Backend Intern',
  );

  static const List<String> resumeRolePresets = [
    'SDE-1 / Backend Intern',
    'Flutter Developer',
    'Full-Stack SDE',
    'Systems Engineer',
  ];

  static const List<String> extractedSkills = [
    'Dart',
    'Flutter',
    'Go',
    'Python',
    'PostgreSQL',
    'Redis',
    'Docker',
    'REST APIs',
    'gRPC',
    'Linux',
    'Git',
    'CI/CD',
    'SQL Indexing',
    'Unit Testing',
    'Riverpod',
    'System Design',
    'WebSockets',
    'JWT Auth',
  ];

  static const List<ResumeProjectHighlight> extractedProjects = [
    ResumeProjectHighlight(
      title: 'PulseDB',
      stack: 'Go · Raft · WAL',
      summary: 'Replicated key-value store supporting leader failover and snapshotting.',
    ),
    ResumeProjectHighlight(
      title: 'CampusRide',
      stack: 'Flutter · PostgreSQL · WebSockets',
      summary: 'Real-time student carpool matching app with route deviation alerts.',
    ),
    ResumeProjectHighlight(
      title: 'DocuLint',
      stack: 'Python · OpenAPI · GitHub Actions',
      summary: 'CLI linter catching breaking schema changes in CI pull requests.',
    ),
    ResumeProjectHighlight(
      title: 'QuizForge',
      stack: 'Dart · Riverpod · REST',
      summary: 'Timed practice engine for core CS exams with mastery tracking.',
    ),
  ];

  static const List<ReadinessTrendPoint> readinessTrend = [
    ReadinessTrendPoint(label: 'S1', score: 71, sessionId: 'VX-2019'),
    ReadinessTrendPoint(label: 'S2', score: 74, sessionId: 'VX-2022'),
    ReadinessTrendPoint(label: 'S3', score: 79, sessionId: 'VX-2026'),
    ReadinessTrendPoint(label: 'S4', score: 76, sessionId: 'VX-2038'),
    ReadinessTrendPoint(label: 'S5', score: 83, sessionId: 'VX-2035'),
    ReadinessTrendPoint(label: 'S6', score: 91, sessionId: 'VX-2031'),
    ReadinessTrendPoint(label: 'S7', score: 84, sessionId: 'VX-2041'),
  ];

  static const List<AppNotificationItem> notifications = [
    AppNotificationItem(
      id: 'n-1',
      title: 'Feedback report ready',
      body: 'Operating Systems viva (VX-2041) scored 84% with 2 follow-up notes.',
      timeAgo: '2h ago',
      unread: true,
    ),
    AppNotificationItem(
      id: 'n-2',
      title: 'Resume indexed',
      body: '18 technical skills and 4 projects extracted for targeted questions.',
      timeAgo: '2d ago',
      unread: true,
    ),
    AppNotificationItem(
      id: 'n-3',
      title: 'Weekly milestone',
      body: 'You completed 4h 35m of spoken mock practice this month.',
      timeAgo: '4d ago',
    ),
  ];

  static DashboardSnapshot buildDashboardSnapshot() {
    return DashboardSnapshot(
      candidateFirstName: 'Alex',
      candidateFullName: 'Alex Rivera',
      candidateInitials: 'AR',
      totalInterviews: 12,
      averageReadiness: 86,
      totalPracticeDuration: const Duration(hours: 4, minutes: 35),
      readinessDelta: 5,
      recentSessions: sessions.take(3).toList(growable: false),
      trendPoints: readinessTrend,
      resume: activeResume,
      notifications: notifications,
    );
  }

  /// Computes a lightweight sample readiness score from historical records.
  static int get averageScore {
    if (sessions.isEmpty) return 0;
    final total = sessions.fold<int>(0, (sum, s) => sum + s.overallScore);
    return (total / sessions.length).round();
  }
}
