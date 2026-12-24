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
      throw const ResumeException('Choose a PDF to upload.');
    }
    final path = '$_userId/${newRequestId()}.pdf';
    try {
      await _client.storage
          .from(_bucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(contentType: 'application/pdf'),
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
