import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/dashboard_repository.dart';
import '../services/interview_engine.dart';
import '../services/interview_models.dart';
import '../services/profile_repository.dart';
import '../services/repository_analysis.dart';
import '../services/resume_repository.dart';
import '../services/session_history_repository.dart';
import '../utils/request_id.dart';
import 'backend_mappers.dart';
import 'voxora_api.dart';
import '../../core/services/practice_repository.dart';

/// [InterviewEngine] whose questions and scores come from the server.
class RemoteInterviewEngine implements InterviewEngine {
  const RemoteInterviewEngine(this._api);

  final VoxoraApi _api;

  @override
  bool get isDemo => false;

  static Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ApiFailure catch (failure) {
      throw InterviewException(
        failure.message,
        code: failure.code,
        canRetry: failure.canRetry,
      );
    }
  }

  Future<InterviewProgress> _progress(String action, JsonMap body) => _guard(
    () async => BackendMappers.progress(await _api.call(action, body)),
  );

  @override
  Future<InterviewProgress> start(
    SessionConfiguration configuration, {
    required String requestId,
  }) => _progress(
    'start_session',
    BackendMappers.startRequest(configuration, requestId),
  );

  @override
  Future<InterviewProgress> resume(String sessionId) =>
      _progress('resume_session', {'session_id': sessionId});

  @override
  Future<InterviewProgress> submitAnswer({
    required String sessionId,
    required String questionId,
    required InterviewAnswer answer,
  }) => _progress('submit_answer', {
    'session_id': sessionId,
    'question_id': questionId,
    'answer': answer.text,
    'input_mode': answer.mode.name,
    'duration_ms': answer.duration.inMilliseconds,
  });

  @override
  Future<void> finish({required String sessionId, required Duration elapsed}) =>
      _guard(
        () => _api.call('finish_session', {
          'session_id': sessionId,
          'duration_seconds': elapsed.inSeconds,
        }),
      );

  @override
  Future<void> abandon(String sessionId) =>
      _guard(() => _api.call('abandon_session', {'session_id': sessionId}));
}

/// [SessionHistoryRepository] reading the signed-in user's own sessions.
class SupabaseSessionHistoryRepository implements SessionHistoryRepository {
  const SupabaseSessionHistoryRepository(this._client);

  static const int _limit = 200;

  final SupabaseClient _client;

  @override
  bool get isDemo => false;

  @override
  Future<List<InterviewSessionRecord>> fetchSessions() async {
    final rows = await _client
        .from('interview_sessions')
        .select(BackendMappers.sessionColumns)
        .neq('status', 'abandoned')
        .order('started_at', ascending: false)
        .limit(_limit);
    return List.unmodifiable(rows.map(BackendMappers.session));
  }

  /// The server records sessions as they happen, so there is nothing to send.
  @override
  Future<void> saveSession(InterviewSessionRecord session) async {}

  @override
  Future<void> deleteSession(String id) =>
      _client.from('interview_sessions').delete().eq('id', id);
}

/// [ProfileRepository] synced to the signed-in user's account.
class SupabaseProfileRepository implements ProfileRepository {
  const SupabaseProfileRepository(this._client, this._userId);

  final SupabaseClient _client;
  final String _userId;

  @override
  bool get isPersistent => true;

  @override
  Future<UserProfile> loadProfile() async {
    if (_userId.isEmpty) return const UserProfile();
    final row = await _client
        .from('profiles')
        .select()
        .eq('user_id', _userId)
        .maybeSingle();
    return row == null ? const UserProfile() : BackendMappers.profile(row);
  }

  @override
  Future<void> saveProfile(UserProfile profile) => _client
      .from('profiles')
      .upsert(BackendMappers.profileRow(profile, _userId));

  @override
  Future<void> clearProfile() =>
      _client.from('profiles').delete().eq('user_id', _userId);
}

/// [ResumeRepository] with private storage and server-side extraction.
class SupabaseResumeRepository implements ResumeRepository {
  const SupabaseResumeRepository(this._client, this._api, this._userId);

  static const String _bucket = 'resumes';
  static const String _wordType =
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document';

  final SupabaseClient _client;
  final VoxoraApi _api;
  final String _userId;

  @override
  bool get isDemo => false;

  @override
  Future<ResumeDocumentDetails?> fetchActiveResume() async {
    final row = await _client
        .from('resumes')
        .select()
        .eq('status', 'ready')
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : BackendMappers.resume(row);
  }

  @override
  Future<ResumeDocumentDetails> uploadResume({
    required String fileName,
    required int fileSizeKb,
    required String roleTarget,
    Uint8List? bytes,
  }) async {
    if (bytes == null) {
      throw const ResumeException('Choose a file to upload.');
    }
    final isPdf = fileName.toLowerCase().endsWith('.pdf');
    final path = '$_userId/${newRequestId()}.${isPdf ? 'pdf' : 'docx'}';
    try {
      await _client.storage
          .from(_bucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: isPdf ? 'application/pdf' : _wordType,
            ),
          );
    } catch (_) {
      throw const ResumeException(
        'The upload did not finish. Check your connection and try again.',
      );
    }
    try {
      final body = await _api.call('analyze_resume', {
        'storage_path': path,
        'file_name': fileName,
        'role_target': roleTarget,
      });
      return BackendMappers.resume(body['resume'] as JsonMap);
    } on ApiFailure catch (failure) {
      throw ResumeException(failure.message);
    }
  }

  @override
  Future<void> removeResume() async {
    final active = await fetchActiveResume();
    final id = active?.profile.id;
    if (id != null) await _api.call('delete_resume', {'resume_id': id});
  }
}

/// [RepositoryAnalysisRepository] using server-side GitHub analysis.
class SupabaseRepositoryAnalysisRepository
    implements RepositoryAnalysisRepository {
  const SupabaseRepositoryAnalysisRepository(this._client, this._api);

  final SupabaseClient _client;
  final VoxoraApi _api;

  @override
  bool get isDemo => false;

  @override
  Future<RepositoryAnalysis?> fetchLatest() async {
    final row = await _client
        .from('repository_analyses')
        .select()
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : BackendMappers.repository(row);
  }

  @override
  Future<RepositoryAnalysis> analyze(String url) =>
      RemoteInterviewEngine._guard(() async {
        final body = await _api.call('analyze_repository', {'url': url});
        return BackendMappers.repository(body['repository'] as JsonMap);
      });

  @override
  Future<void> remove(String id) =>
      _client.from('repository_analyses').delete().eq('id', id);
}

/// [DashboardRepository] showing the user's real resume.
///
/// There is no notification service yet, so none are shown.
class BackendDashboardRepository implements DashboardRepository {
  const BackendDashboardRepository(this._resumes);

  final ResumeRepository _resumes;

  @override
  Future<DashboardSnapshot> fetchOverview() async {
    final resume = await _resumes.fetchActiveResume();
    return DashboardSnapshot(resume: resume?.profile);
  }
}

/// [PracticeRepository] marked by the server.
class SupabasePracticeRepository implements PracticeRepository {
  const SupabasePracticeRepository(this._client, this._api, this._userId);

  static const int _limit = 300;

  final SupabaseClient _client;
  final VoxoraApi _api;
  final String _userId;

  @override
  bool get isAvailable => true;

  @override
  Future<List<PracticeAttempt>> fetchAttempts() async {
    final rows = await _client
        .from('practice_attempts')
        .select()
        .order('created_at', ascending: false)
        .limit(_limit);
    return List.unmodifiable(rows.map(BackendMappers.practice));
  }

  Future<PracticeAttempt> _call(String action, JsonMap body) =>
      RemoteInterviewEngine._guard(() async {
        final reply = await _api.call(action, body);
        return BackendMappers.practice(reply['attempt'] as JsonMap);
      });

  @override
  Future<PracticeAttempt> nextQuestion({
    required String requestId,
    required String topic,
    required InterviewDifficulty difficulty,
  }) => _call('start_practice', {
    'request_id': requestId,
    'topic': topic,
    'difficulty': difficulty.name,
  });

  @override
  Future<PracticeAttempt> retry({
    required String requestId,
    required String attemptId,
  }) =>
      _call('start_practice', {'request_id': requestId, 'retry_of': attemptId});

  @override
  Future<PracticeAttempt> submit({
    required String attemptId,
    required String answer,
  }) => _call('answer_practice', {'attempt_id': attemptId, 'answer': answer});

  @override
  Future<void> clearHistory() =>
      _client.from('practice_attempts').delete().eq('user_id', _userId);
}

/// Everything stored about the signed-in user. Row-level security limits each
/// query to their own rows. Reads in pages, so long histories are complete.
Future<Map<String, Object?>> readAccountData(SupabaseClient client) async {
  const pageSize = 500;
  Future<List<JsonMap>> all(String table, String columns, String order) async {
    final rows = <JsonMap>[];
    while (true) {
      final page = await client
          .from(table)
          .select(columns)
          .order(order)
          .range(rows.length, rows.length + pageSize - 1);
      rows.addAll(page);
      if (page.length < pageSize) return rows;
    }
  }

  return {
    'exported_at': DateTime.now().toUtc().toIso8601String(),
    'email': client.auth.currentUser?.email,
    'profile': await all('profiles', '*', 'created_at'),
    'resumes': await all('resumes', '*', 'created_at'),
    'repositories': await all('repository_analyses', '*', 'created_at'),
    'interviews': await all(
      'interview_sessions',
      '*, ${BackendMappers.sessionDetailColumns}',
      'started_at',
    ),
    'practice': await all('practice_attempts', '*', 'created_at'),
  };
}
