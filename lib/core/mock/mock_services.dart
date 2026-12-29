import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/auth_repository.dart';
import '../services/dashboard_repository.dart';
import '../services/interview_engine.dart';
import '../services/interview_models.dart';
import '../services/key_value_store.dart';
import '../services/profile_repository.dart';
import '../services/repository_analysis.dart';
import '../services/resume_repository.dart';
import '../services/session_history_repository.dart';
import '../services/settings_repository.dart';
import '../services/voice_service.dart';
import 'sample_data.dart';
import '../../core/services/practice_repository.dart';

/// Provider for the active [InterviewEngine].
/// Override this in `ProviderScope` when connecting a live AI backend.
final interviewEngineProvider = Provider<InterviewEngine>(
  (ref) =>
      MockInterviewEngine(history: ref.watch(sessionHistoryRepositoryProvider)),
);

/// Provider for the active [VoiceService].
/// Override this in `ProviderScope` when connecting real audio/STT/TTS plugins.
final voiceServiceProvider = Provider<VoiceService>((ref) {
  final service = MockVoiceService();
  ref.onDispose(service.dispose);
  return service;
});

/// Provider for the active [SessionHistoryRepository].
/// Override this in `ProviderScope` when real sessions are available.
final sessionHistoryRepositoryProvider = Provider<SessionHistoryRepository>(
  (ref) => MockSessionHistoryRepository(),
);

/// Demo [SessionHistoryRepository] seeded with [VoxoraSampleData.sessions].
class MockSessionHistoryRepository implements SessionHistoryRepository {
  MockSessionHistoryRepository({
    List<InterviewSessionRecord>? initialSessions,
    this.latency = Duration.zero,
  }) : _sessions = [...initialSessions ?? VoxoraSampleData.sessions];

  final Duration latency;
  final List<InterviewSessionRecord> _sessions;

  @override
  bool get isDemo => true;

  @override
  Future<List<InterviewSessionRecord>> fetchSessions() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    return List.unmodifiable(_sessions);
  }

  @override
  Future<void> saveSession(InterviewSessionRecord session) async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    _sessions
      ..removeWhere((existing) => existing.id == session.id)
      ..add(session);
  }

  @override
  Future<void> deleteSession(String id) async {
    _sessions.removeWhere((session) => session.id == id);
  }
}

/// Provider for on-device user data storage.
/// In-memory by default for tests; `main()` overrides it with persistent storage.
final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => InMemoryKeyValueStore(),
);

/// Provider for the active [ProfileRepository].
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => LocalProfileRepository(ref.watch(keyValueStoreProvider)),
);

/// Provider for the active [SettingsRepository].
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => LocalSettingsRepository(ref.watch(keyValueStoreProvider)),
);

/// In-memory [KeyValueStore] that keeps values only until the app closes.
class InMemoryKeyValueStore implements KeyValueStore {
  final Map<String, String> _values = {};

  @override
  bool get isPersistent => false;

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _values.remove(key);
  }
}

/// Provider for the active [DashboardRepository].
/// Override this in `ProviderScope` for live backend calls or widget tests.
final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => MockDashboardRepository(
    resumeRepository: ref.watch(resumeRepositoryProvider),
  ),
);

/// Async overview data powering Screen 08 (Main Dashboard).
final dashboardOverviewProvider = FutureProvider<DashboardSnapshot>(
  (ref) => ref.watch(dashboardRepositoryProvider).fetchOverview(),
  retry: (retryCount, error) => null,
);

/// Deterministic mock [DashboardRepository] returning realistic sample data.
class MockDashboardRepository implements DashboardRepository {
  MockDashboardRepository({
    required this.resumeRepository,
    this.latency = Duration.zero,
  });

  /// Source of the resume card, so it always matches the Resume screen.
  final ResumeRepository resumeRepository;

  final Duration latency;

  @override
  Future<DashboardSnapshot> fetchOverview() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    final resume = await resumeRepository.fetchActiveResume();
    return VoxoraSampleData.buildDashboardSnapshot(resume: resume?.profile);
  }
}

/// Provider for the active [ResumeRepository].
/// Override this in `ProviderScope` for live file upload/parsing or tests.
final resumeRepositoryProvider = Provider<ResumeRepository>(
  (ref) => MockResumeRepository(),
);

/// Deterministic mock [ResumeRepository] backed by sample student data.
class MockResumeRepository implements ResumeRepository {
  MockResumeRepository({this.initialDetails, this.latency = Duration.zero});

  final ResumeDocumentDetails? initialDetails;
  final Duration latency;
  ResumeDocumentDetails? _current;
  bool _initialized = false;

  @override
  bool get isDemo => true;

  ResumeDocumentDetails? _ensureInit() {
    if (!_initialized) {
      _initialized = true;
      _current =
          initialDetails ??
          ResumeDocumentDetails(
            profile: VoxoraSampleData.activeResume,
            skills: VoxoraSampleData.extractedSkills,
            projects: VoxoraSampleData.extractedProjects,
          );
    }
    return _current;
  }

  @override
  Future<ResumeDocumentDetails?> fetchActiveResume() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    return _ensureInit();
  }

  @override
  Future<ResumeDocumentDetails> uploadResume({
    required String fileName,
    required int fileSizeKb,
    required String roleTarget,
    Uint8List? bytes,
  }) async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    final uploaded = ResumeDocumentDetails(
      profile: ResumeProfile(
        fileName: fileName,
        status: ResumeStatus.ready,
        updatedAt: DateTime.now(),
        fileSizeKb: fileSizeKb,
        skillsDetected: VoxoraSampleData.extractedSkills.length,
        projectsDetected: VoxoraSampleData.extractedProjects.length,
        roleTarget: roleTarget,
        // No file is read, so the parsed content is always sample data.
        isSample: true,
      ),
      skills: VoxoraSampleData.extractedSkills,
      projects: VoxoraSampleData.extractedProjects,
    );
    _initialized = true;
    _current = uploaded;
    return uploaded;
  }

  @override
  Future<void> removeResume() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    _initialized = true;
    _current = null;
  }
}

/// Demo [InterviewEngine] asking fixed practice questions.
///
/// It never evaluates: finished interviews are stored without a score, because
/// there is no AI to judge them. Progress lasts until the app closes.
class MockInterviewEngine implements InterviewEngine {
  MockInterviewEngine({this.history, this.now = DateTime.now});

  /// Receives finished interviews, so they appear in History.
  final SessionHistoryRepository? history;
  final DateTime Function() now;

  static const List<String> _prompts = [
    'Walk me through the core trade-off you would evaluate first when approaching this topic.',
    'Can you give a concrete failure mode and explain how you would detect it early?',
    'If latency doubled under peak load, what would you measure before changing architecture?',
    'Summarize how you would verify correctness in a concise, testable way.',
  ];

  final Map<String, InterviewProgress> _sessions = {};

  @override
  bool get isDemo => true;

  @override
  Future<InterviewProgress> start(
    SessionConfiguration configuration, {
    required String requestId,
  }) async {
    return _sessions.putIfAbsent(
      'demo-$requestId',
      () => InterviewProgress(
        sessionId: 'demo-$requestId',
        configuration: configuration,
        questions: [
          InterviewQuestion(
            id: 'demo-$requestId-1',
            position: 1,
            text:
                'Welcome to your ${configuration.mode.label.toLowerCase()} '
                'session on ${configuration.topic}. To start, explain the '
                'core principle that matters most here.',
          ),
        ],
        answers: const {},
      ),
    );
  }

  InterviewProgress _open(String sessionId) {
    final progress = _sessions[sessionId];
    if (progress == null) {
      throw const InterviewException(
        'This demo interview ended when the app closed.',
        canRetry: false,
      );
    }
    return progress;
  }

  @override
  Future<InterviewProgress> resume(String sessionId) async => _open(sessionId);

  @override
  Future<InterviewProgress> submitAnswer({
    required String sessionId,
    required String questionId,
    required InterviewAnswer answer,
  }) async {
    final progress = _open(sessionId);
    final answers = {...progress.answers};
    answers.putIfAbsent(questionId, () => answer);
    final count = progress.questions.length;
    final needsQuestion =
        answers.length == count &&
        count < progress.configuration.targetQuestions;
    return _sessions[sessionId] = InterviewProgress(
      sessionId: sessionId,
      configuration: progress.configuration,
      questions: [
        ...progress.questions,
        if (needsQuestion)
          InterviewQuestion(
            id: '$sessionId-${count + 1}',
            position: count + 1,
            text: _prompts[(count - 1) % _prompts.length],
          ),
      ],
      answers: answers,
    );
  }

  @override
  Future<void> finish({
    required String sessionId,
    required Duration elapsed,
  }) async {
    final progress = _open(sessionId);
    final answered = progress.answers.values
        .where((answer) => answer.mode != AnswerMode.skipped)
        .length;
    if (answered > 0) {
      await history?.saveSession(
        InterviewSessionRecord(
          id: sessionId,
          mode: progress.configuration.mode,
          topic: progress.configuration.topic,
          difficulty: progress.configuration.difficulty,
          completedAt: now(),
          duration: elapsed,
          overallScore: null,
          stage: SessionStage.awaitingEvaluation,
          questionsAnswered: answered,
          totalQuestions: progress.configuration.targetQuestions,
          summary: '',
          strengths: const [],
          improvements: const [],
          rubric: const [],
          transcript: const [],
          answers: [
            for (final question in progress.questions)
              if (progress.answers[question.id] case final answer?)
                AnswerReview(
                  question: question.text,
                  answer: answer.mode == AnswerMode.skipped
                      ? null
                      : answer.text,
                ),
          ],
        ),
      );
    }
    _sessions.remove(sessionId);
  }

  @override
  Future<void> abandon(String sessionId) async => _sessions.remove(sessionId);
}

/// Mock [VoiceService] that never opens the microphone or speaker.
///
/// It reports voice as unavailable, so interviews fall back to typed answers
/// instead of pretending to have heard something.
class MockVoiceService implements VoiceService {
  final StreamController<VoicePhase> _phaseController =
      StreamController<VoicePhase>.broadcast();

  @override
  Stream<VoicePhase> get phaseStream => _phaseController.stream;

  @override
  Stream<String> get transcriptStream => const Stream.empty();

  @override
  Stream<VoiceProblem> get problemStream => const Stream.empty();

  @override
  VoiceProblem? get lastProblem => VoiceProblem.unsupported;

  @override
  Future<bool> checkAvailability() async => false;

  @override
  Future<void> startListening() async {}

  @override
  Future<String> stopListening() async => '';

  @override
  Future<void> speakPrompt(String text) async {}

  @override
  Future<void> stop() async => _phaseController.add(VoicePhase.idle);

  @override
  Future<void> dispose() => _phaseController.close();
}

/// Provider for the active [AuthRepository]; demo mode has no accounts.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => const DemoAuthRepository(),
);

/// Provider for the active [RepositoryAnalysisRepository].
final repositoryAnalysisRepositoryProvider =
    Provider<RepositoryAnalysisRepository>(
      (ref) => const DemoRepositoryAnalysisRepository(),
    );

/// Demo [RepositoryAnalysisRepository]: analysis needs the backend.
class DemoRepositoryAnalysisRepository implements RepositoryAnalysisRepository {
  const DemoRepositoryAnalysisRepository();

  @override
  bool get isDemo => true;

  @override
  Future<RepositoryAnalysis?> fetchLatest() async => null;

  @override
  Future<RepositoryAnalysis> analyze(String url) => Future.error(
    const InterviewException(
      'Repository analysis is not available in demo mode.',
      canRetry: false,
    ),
  );

  @override
  Future<void> remove(String id) async {}
}

/// Practice questions with instant marking; needs the server.
final practiceRepositoryProvider = Provider<PracticeRepository>(
  (ref) => const UnavailablePracticeRepository(),
);
