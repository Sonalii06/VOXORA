import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException;
import 'package:voxora/core/backend/backend_mappers.dart';
import 'package:voxora/core/backend/supabase_auth_repository.dart';
import 'package:voxora/core/backend/supabase_repositories.dart';
import 'package:voxora/core/backend/voxora_api.dart';
import 'package:voxora/core/services/interview_engine.dart';
import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/services/profile_repository.dart';
import 'package:voxora/core/utils/request_id.dart';

JsonMap _session({String status = 'evaluated', Object? evaluation}) => {
  'id': 's1',
  'mode': 'projectDefence',
  'topic': 'Testing',
  'difficulty': 'rigorous',
  'target_questions': 2,
  'status': status,
  'started_at': '2026-12-24T10:00:00Z',
  'last_activity_at': '2026-12-24T10:05:00Z',
  'completed_at': null,
  'duration_seconds': 95,
  'session_questions': [
    {
      'position': 2,
      'kind': 'follow_up',
      'prompt': 'Why?',
      'asked_at': '2026-12-24T10:02:00Z',
      'session_answers': {
        'answer': '',
        'input_mode': 'skipped',
        'answered_at': '2026-12-24T10:03:00Z',
      },
      'answer_feedback': null,
    },
    {
      'position': 1,
      'kind': 'primary',
      'prompt': 'What?',
      'asked_at': '2026-12-24T10:00:05Z',
      'session_answers': {
        'answer': 'Because',
        'input_mode': 'voice',
        'answered_at': '2026-12-24T10:01:00Z',
      },
      'answer_feedback': {
        'score': 64,
        'feedback': 'Go deeper',
        'stronger_answer': 'Say more',
        'missing_concepts': ['Paging'],
      },
    },
  ],
  'session_evaluations': evaluation,
};

const _evaluation = {
  'overall_score': 61,
  'summary': 'Fair',
  'strengths': ['Clear'],
  'improvements': ['Depth'],
  'rubric_scores': [
    {'position': 2, 'dimension': 'B', 'score': 60, 'rationale': 'b'},
    {'position': 1, 'dimension': 'A', 'score': 62, 'rationale': 'a'},
  ],
};

void main() {
  test('maps an evaluated session in question order', () {
    final record = BackendMappers.session(_session(evaluation: _evaluation));

    expect(record.mode, InterviewMode.projectDefence);
    expect(record.overallScore, 61);
    expect(record.status, SessionStatus.partial);
    expect(record.duration, const Duration(seconds: 95));
    expect(record.rubric.map((r) => r.label), ['A', 'B']);
    expect(record.answers.map((a) => a.question), ['What?', 'Why?']);
    expect(record.answers.first.score, 64);
    expect(record.answers.first.missingConcepts, ['Paging']);
    expect(record.answers.last.answer, isNull);
    expect(record.answers.last.isFollowUp, isTrue);
    expect(record.questionsAnswered, 1);
    expect(record.transcript, hasLength(3));
    expect(record.transcript[1].timestamp, const Duration(minutes: 1));
  });

  test('never shows a score without an evaluation', () {
    for (final status in ['in_progress', 'awaiting_evaluation', 'evaluated']) {
      final record = BackendMappers.session(_session(status: status));
      expect(record.overallScore, isNull);
      expect(record.isScored, isFalse);
    }
    expect(
      BackendMappers.session(_session(status: 'in_progress')).status,
      SessionStatus.inProgress,
    );
  });

  test('maps practice attempts before and after marking', () {
    final open = BackendMappers.practice({
      'id': 'p1',
      'topic': 'DBMS',
      'difficulty': 'rigorous',
      'prompt': 'What is a deadlock?',
      'hint': null,
      'answer': null,
      'score': null,
      'missing_concepts': <String>[],
      'created_at': '2026-12-29T10:00:00Z',
    });
    expect(open.isMarked, isFalse);
    expect(open.difficulty, InterviewDifficulty.rigorous);

    final marked = BackendMappers.practice({
      'id': 'p1',
      'topic': 'DBMS',
      'difficulty': 'rigorous',
      'prompt': 'What is a deadlock?',
      'answer': 'Two transactions waiting on each other.',
      'score': 60,
      'feedback': 'Name the four conditions.',
      'stronger_answer': 'A cycle of waits.',
      'missing_concepts': ['Hold and wait'],
      'created_at': '2026-12-29T10:00:00Z',
    });
    expect(marked.isCorrect, isTrue);
    expect(marked.missingConcepts, ['Hold and wait']);
  });

  test('profiles survive the round trip to the database', () {
    const profile = UserProfile(
      fullName: 'Priya Nair',
      degree: 'MCA',
      graduationYear: 2027,
      skills: ['Dart'],
    );
    final row = BackendMappers.profileRow(profile, 'u1');
    expect(row['user_id'], 'u1');
    expect(BackendMappers.profile(row), profile);
  });

  group('RemoteInterviewEngine', () {
    final state = {
      'session': {
        'id': 's1',
        'status': 'in_progress',
        'mode': 'viva',
        'topic': 'OS',
        'difficulty': 'intermediate',
        'target_questions': 4,
        'target_minutes': 15,
        'pressure_mode': true,
      },
      'questions': [
        {'id': 'q1', 'position': 1, 'kind': 'primary', 'prompt': 'One'},
        {'id': 'q2', 'position': 2, 'kind': 'follow_up', 'prompt': 'Two'},
      ],
      'answers': [
        {
          'question_id': 'q1',
          'answer': 'A',
          'input_mode': 'voice',
          'duration_ms': 4000,
        },
      ],
    };

    test('sends the setup and reads the open question', () async {
      final sent = <JsonMap>[];
      final engine = RemoteInterviewEngine(
        VoxoraApi((body) async {
          sent.add(body);
          return state;
        }),
      );
      final progress = await engine.start(
        const SessionConfiguration(
          mode: InterviewMode.viva,
          topic: 'OS',
          difficulty: InterviewDifficulty.intermediate,
          targetQuestions: 4,
          targetDuration: Duration(minutes: 15),
          useResumeContext: false,
          resumeId: 'r1',
        ),
        requestId: 'req',
      );

      expect(sent.single['action'], 'start_session');
      expect(sent.single['request_id'], 'req');
      expect(sent.single['resume_id'], isNull, reason: 'resume is turned off');
      expect(progress.currentQuestion?.id, 'q2');
      expect(progress.currentQuestion?.isFollowUp, isTrue);
      expect(progress.configuration.pressureMode, isTrue);
      expect(progress.answeredDuration, const Duration(seconds: 4));
    });

    Future<InterviewException> failure(ApiTransport transport) async {
      final engine = RemoteInterviewEngine(
        VoxoraApi(transport, timeout: const Duration(milliseconds: 10)),
      );
      try {
        await engine.resume('s1');
      } on InterviewException catch (error) {
        return error;
      }
      fail('expected a failure');
    }

    test('explains server, network, and timeout failures', () async {
      final limit = await failure(
        (_) => throw const FunctionException(
          status: 429,
          details: {
            'error': {
              'code': 'daily_limit',
              'message': 'Limit reached',
              'retryable': false,
            },
          },
        ),
      );
      expect(limit.message, 'Limit reached');
      expect(limit.canRetry, isFalse);

      final offline = await failure((_) => throw Exception('socket'));
      expect(offline.code, 'offline');
      expect(offline.message, isNot(contains('socket')));

      final slow = await failure((_) => Completer<Object?>().future);
      expect(slow.code, 'timeout');

      final odd = await failure((_) async => {'session': null});
      expect(odd.code, 'bad_response');
    });
  });

  test('auth errors never leak internals', () {
    expect(
      SupabaseAuthRepository.messageFor('invalid_credentials'),
      contains('do not match'),
    );
    expect(
      SupabaseAuthRepository.messageFor('pg_boom'),
      'Something went wrong. Try again.',
    );
  });

  test('request ids are valid version 4 UUIDs', () {
    final pattern = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    final ids = {for (var i = 0; i < 100; i++) newRequestId()};
    expect(ids, hasLength(100));
    expect(ids.every(pattern.hasMatch), isTrue);
  });
}
