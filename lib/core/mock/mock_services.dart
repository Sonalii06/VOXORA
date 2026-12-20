import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/dashboard_repository.dart';
import '../services/interview_engine.dart';
import '../services/interview_models.dart';
import '../services/resume_repository.dart';
import '../services/voice_service.dart';
import 'sample_data.dart';

/// Provider for the active [InterviewEngine].
/// Override this in `ProviderScope` when connecting a live AI backend.
final interviewEngineProvider = Provider<InterviewEngine>(
  (ref) => MockInterviewEngine(),
);

/// Provider for the active [VoiceService].
/// Override this in `ProviderScope` when connecting real audio/STT/TTS plugins.
final voiceServiceProvider = Provider<VoiceService>((ref) {
  final service = MockVoiceService();
  ref.onDispose(service.dispose);
  return service;
});

/// Provider exposing session history records backed by sample data.
final sessionHistoryProvider = Provider<List<InterviewSessionRecord>>(
  (ref) => VoxoraSampleData.sessions,
);

/// Provider for the active [DashboardRepository].
/// Override this in `ProviderScope` for live backend calls or widget tests.
final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => MockDashboardRepository(),
);

/// Async overview data powering Screen 08 (Main Dashboard).
final dashboardOverviewProvider = FutureProvider<DashboardSnapshot>(
  (ref) => ref.watch(dashboardRepositoryProvider).fetchOverview(),
  retry: (retryCount, error) => null,
);

/// Deterministic mock [DashboardRepository] returning realistic sample data.
class MockDashboardRepository implements DashboardRepository {
  MockDashboardRepository({this.latency = Duration.zero});

  final Duration latency;

  @override
  Future<DashboardSnapshot> fetchOverview() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    return VoxoraSampleData.buildDashboardSnapshot();
  }
}

/// Provider for the active [ResumeRepository].
/// Override this in `ProviderScope` for live file upload/parsing or tests.
final resumeRepositoryProvider = Provider<ResumeRepository>(
  (ref) => MockResumeRepository(),
);

/// Deterministic mock [ResumeRepository] backed by sample student data.
class MockResumeRepository implements ResumeRepository {
  MockResumeRepository({
    this.initialDetails,
    this.latency = Duration.zero,
  });

  final ResumeDocumentDetails? initialDetails;
  final Duration latency;
  ResumeDocumentDetails? _current;
  bool _initialized = false;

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

/// Deterministic mock [InterviewEngine] for frontend prototyping.
class MockInterviewEngine implements InterviewEngine {
  static const List<String> _prompts = [
    'Walk me through the core trade-off you would evaluate first when approaching this topic.',
    'Can you give a concrete failure mode and explain how you would detect it early?',
    'If latency doubled under peak load, what would you measure before changing architecture?',
    'Summarize how you would verify correctness in a concise, testable way.',
  ];

  @override
  Future<TranscriptTurn> startSession(
    SessionConfiguration configuration,
  ) async {
    return TranscriptTurn(
      id: 'turn-0',
      speaker: TranscriptSpeaker.interviewer,
      timestamp: Duration.zero,
      text:
          'Welcome to your ${configuration.mode.label.toLowerCase()} session on '
          '${configuration.topic}. To start, explain the core principle that matters most here.',
    );
  }

  @override
  Future<TranscriptTurn?> submitResponse({
    required SessionConfiguration configuration,
    required int turnIndex,
    required String candidateResponse,
  }) async {
    if (turnIndex >= configuration.targetQuestions) return null;

    final prompt = _prompts[turnIndex % _prompts.length];
    return TranscriptTurn(
      id: 'turn-$turnIndex',
      speaker: TranscriptSpeaker.interviewer,
      timestamp: Duration(seconds: turnIndex * 45),
      text: prompt,
    );
  }

  @override
  Future<InterviewSessionRecord> finalizeSession({
    required SessionConfiguration configuration,
    required List<TranscriptTurn> transcript,
    required Duration elapsed,
  }) async {
    final answered = transcript
        .where((turn) => turn.speaker == TranscriptSpeaker.candidate)
        .length;

    return InterviewSessionRecord(
      id: 'VX-MOCK',
      mode: configuration.mode,
      topic: configuration.topic,
      difficulty: configuration.difficulty,
      completedAt: DateTime.now(),
      duration: elapsed,
      overallScore: 82,
      questionsAnswered: answered,
      totalQuestions: configuration.targetQuestions,
      summary:
          'Simulated frontend evaluation generated locally using sample scoring data.',
      strengths: const [
        'Maintained structured answers across the session.',
        'Addressed follow-up prompts directly.',
      ],
      improvements: const [
        'Connect the live evaluation backend to receive real rubric analysis.',
      ],
      rubric: const [
        RubricCriterion(
          label: 'Technical Accuracy',
          score: 84,
          summary: 'Sample score placeholder.',
        ),
        RubricCriterion(
          label: 'Clarity & Structure',
          score: 80,
          summary: 'Sample score placeholder.',
        ),
      ],
      transcript: transcript,
    );
  }
}

/// No-op mock [VoiceService] that simulates phase transitions locally.
class MockVoiceService implements VoiceService {
  final StreamController<VoicePhase> _phaseController =
      StreamController<VoicePhase>.broadcast();

  @override
  Stream<VoicePhase> get phaseStream => _phaseController.stream;

  @override
  Future<bool> checkAvailability() async => true;

  @override
  Future<void> startListening() async {
    _phaseController.add(VoicePhase.listening);
  }

  @override
  Future<String> stopListening() async {
    _phaseController.add(VoicePhase.processing);
    return 'Simulated spoken response captured for frontend preview.';
  }

  @override
  Future<void> speakPrompt(String text) async {
    _phaseController.add(VoicePhase.aiSpeaking);
  }

  @override
  Future<void> stop() async {
    _phaseController.add(VoicePhase.idle);
  }

  @override
  Future<void> dispose() async {
    await _phaseController.close();
  }
}
