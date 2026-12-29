import '../services/interview_engine.dart';
import '../services/interview_models.dart';
import '../services/profile_repository.dart';
import '../services/repository_analysis.dart';
import '../services/resume_repository.dart';
import 'voxora_api.dart';
import '../../core/services/practice_repository.dart';

/// Conversions between database rows and app models.
abstract final class BackendMappers {
  static List<JsonMap> _rows(Object? value) => switch (value) {
    final List<dynamic> list => list.whereType<JsonMap>().toList(),
    // One-to-one relations are returned as a single object.
    final JsonMap row => [row],
    // Growable, because callers sort the result.
    _ => [],
  };

  static JsonMap? _row(Object? value) => _rows(value).firstOrNull;

  static List<String> _strings(Object? value) =>
      value is List ? List.unmodifiable(value.whereType<String>()) : const [];

  static String _text(Object? value) => value is String ? value : '';

  static int _int(Object? value) => value is num ? value.toInt() : 0;

  static DateTime _time(Object? value) =>
      DateTime.tryParse(_text(value))?.toLocal() ??
      DateTime.fromMillisecondsSinceEpoch(0);

  static T _byName<T extends Enum>(List<T> values, Object? name, T fallback) =>
      values.where((value) => value.name == name).firstOrNull ?? fallback;

  // -- Sessions -------------------------------------------------------------

  /// Columns needed by [session].
  static const String sessionColumns =
      'id, mode, topic, difficulty, target_questions, status, started_at, '
      'last_activity_at, completed_at, duration_seconds, '
      '$sessionDetailColumns';

  /// Questions, answers, and evaluation belonging to a session.
  static const String sessionDetailColumns =
      'session_questions(position, kind, prompt, asked_at, '
      'session_answers(answer, input_mode, answered_at), '
      'answer_feedback(score, feedback, stronger_answer, missing_concepts)), '
      'session_evaluations(overall_score, summary, strengths, improvements, '
      'rubric_scores(position, dimension, score, rationale))';

  static InterviewSessionRecord session(JsonMap row) {
    final started = _time(row['started_at']);
    final questions = _rows(row['session_questions'])
      ..sort((a, b) => _int(a['position']).compareTo(_int(b['position'])));
    final evaluation = _row(row['session_evaluations']);
    final rubric = _rows(evaluation?['rubric_scores'])
      ..sort((a, b) => _int(a['position']).compareTo(_int(b['position'])));

    final transcript = <TranscriptTurn>[];
    final answers = <AnswerReview>[];
    var answered = 0;
    for (final question in questions) {
      final position = _int(question['position']);
      transcript.add(
        TranscriptTurn(
          id: 'q$position',
          speaker: TranscriptSpeaker.interviewer,
          text: _text(question['prompt']),
          timestamp: _since(started, question['asked_at']),
        ),
      );
      final answer = _row(question['session_answers']);
      if (answer == null) continue;
      final skipped = answer['input_mode'] == 'skipped';
      if (!skipped) {
        answered++;
        transcript.add(
          TranscriptTurn(
            id: 'a$position',
            speaker: TranscriptSpeaker.candidate,
            text: _text(answer['answer']),
            timestamp: _since(started, answer['answered_at']),
          ),
        );
      }
      final feedback = _row(question['answer_feedback']);
      answers.add(
        AnswerReview(
          question: _text(question['prompt']),
          isFollowUp: question['kind'] == 'follow_up',
          answer: skipped ? null : _text(answer['answer']),
          score: feedback == null ? null : _int(feedback['score']),
          feedback: _text(feedback?['feedback']),
          strongerAnswer: _text(feedback?['stronger_answer']),
          missingConcepts: _strings(feedback?['missing_concepts']),
        ),
      );
    }

    return InterviewSessionRecord(
      id: _text(row['id']),
      mode: _byName(InterviewMode.values, row['mode'], InterviewMode.viva),
      topic: _text(row['topic']),
      difficulty: _byName(
        InterviewDifficulty.values,
        row['difficulty'],
        InterviewDifficulty.intermediate,
      ),
      completedAt: _time(row['completed_at'] ?? row['last_activity_at']),
      duration: Duration(seconds: _int(row['duration_seconds'])),
      stage: switch (row['status']) {
        'in_progress' => SessionStage.inProgress,
        'evaluated' when evaluation != null => SessionStage.evaluated,
        _ => SessionStage.awaitingEvaluation,
      },
      overallScore: evaluation == null
          ? null
          : _int(evaluation['overall_score']),
      questionsAnswered: answered,
      totalQuestions: _int(row['target_questions']),
      summary: _text(evaluation?['summary']),
      strengths: _strings(evaluation?['strengths']),
      improvements: _strings(evaluation?['improvements']),
      rubric: [
        for (final score in rubric)
          RubricCriterion(
            label: _text(score['dimension']),
            score: _int(score['score']),
            summary: _text(score['rationale']),
          ),
      ],
      transcript: transcript,
      answers: answers,
    );
  }

  static Duration _since(DateTime start, Object? time) {
    final offset = _time(time).difference(start);
    return offset.isNegative ? Duration.zero : offset;
  }

  // -- Live interview -------------------------------------------------------

  static JsonMap startRequest(SessionConfiguration c, String requestId) => {
    'request_id': requestId,
    'mode': c.mode.name,
    'topic': c.topic,
    'difficulty': c.difficulty.name,
    'target_questions': c.targetQuestions,
    'target_minutes': c.targetDuration.inMinutes,
    'follow_up_probing': c.followUpProbing,
    'pressure_mode': c.pressureMode,
    'allow_hints': c.allowHints,
    'resume_id': c.useResumeContext ? c.resumeId : null,
    'repository_id': c.repositoryId,
  };

  static InterviewProgress progress(JsonMap body) {
    final session = _row(body['session']);
    if (session == null || _text(session['id']).isEmpty) {
      throw const ApiFailure('bad_response', 'The server sent an odd reply.');
    }
    return InterviewProgress(
      sessionId: _text(session['id']),
      isOpen: session['status'] == 'in_progress',
      configuration: SessionConfiguration(
        mode: _byName(
          InterviewMode.values,
          session['mode'],
          InterviewMode.viva,
        ),
        topic: _text(session['topic']),
        difficulty: _byName(
          InterviewDifficulty.values,
          session['difficulty'],
          InterviewDifficulty.intermediate,
        ),
        targetQuestions: _int(session['target_questions']),
        targetDuration: Duration(minutes: _int(session['target_minutes'])),
        followUpProbing: session['follow_up_probing'] == true,
        pressureMode: session['pressure_mode'] == true,
        allowHints: session['allow_hints'] == true,
        useResumeContext: session['resume_id'] != null,
      ),
      questions: [
        for (final row in _rows(body['questions']))
          InterviewQuestion(
            id: _text(row['id']),
            position: _int(row['position']),
            text: _text(row['prompt']),
            isFollowUp: row['kind'] == 'follow_up',
            hint: _text(row['hint']),
          ),
      ],
      answers: {
        for (final row in _rows(body['answers']))
          _text(row['question_id']): InterviewAnswer(
            text: _text(row['answer']),
            mode: _byName(
              AnswerMode.values,
              row['input_mode'],
              AnswerMode.text,
            ),
            duration: Duration(milliseconds: _int(row['duration_ms'])),
          ),
      },
    );
  }

  // -- Resume and repository ------------------------------------------------

  static ResumeDocumentDetails resume(JsonMap row) {
    final skills = _strings(row['skills']);
    final projects = [
      for (final project in _rows(row['projects']))
        ResumeProjectHighlight(
          title: _text(project['title']),
          stack: _text(project['stack']),
          summary: _text(project['summary']),
        ),
    ];
    final role = _text(row['role_target']);
    return ResumeDocumentDetails(
      profile: ResumeProfile(
        id: _text(row['id']),
        fileName: _text(row['file_name']),
        status: ResumeStatus.ready,
        updatedAt: _time(row['created_at']),
        fileSizeKb: (_int(row['file_size_bytes']) / 1024).ceil(),
        skillsDetected: skills.length,
        projectsDetected: projects.length,
        roleTarget: role.isEmpty ? null : role,
      ),
      skills: skills,
      projects: projects,
      education: [
        for (final entry in _rows(row['education']))
          _line([
            entry['qualification'],
            entry['institution'],
            entry['period'],
          ]),
      ],
      experience: [
        for (final entry in _rows(row['experience']))
          ResumeProjectHighlight(
            title: _line([entry['role'], entry['organisation']]),
            stack: _text(entry['period']),
            summary: _text(entry['summary']),
          ),
      ],
    );
  }

  static String _line(List<Object?> parts) =>
      parts.map(_text).where((part) => part.isNotEmpty).join(' · ');

  static PracticeAttempt practice(JsonMap row) => PracticeAttempt(
    id: _text(row['id']),
    topic: _text(row['topic']),
    difficulty: _byName(
      InterviewDifficulty.values,
      row['difficulty'],
      InterviewDifficulty.intermediate,
    ),
    question: _text(row['prompt']),
    createdAt: _time(row['created_at']),
    hint: _text(row['hint']),
    answer: _text(row['answer']),
    score: row['score'] == null ? null : _int(row['score']),
    feedback: _text(row['feedback']),
    strongerAnswer: _text(row['stronger_answer']),
    missingConcepts: _strings(row['missing_concepts']),
  );

  static RepositoryAnalysis repository(JsonMap row) => RepositoryAnalysis(
    id: _text(row['id']),
    fullName: '${_text(row['owner'])}/${_text(row['name'])}',
    url: _text(row['url']),
    summary: _text(row['summary']),
    stack: _strings(row['stack']),
    components: [
      for (final component in _rows(row['components']))
        RepositoryComponent(
          path: _text(component['path']),
          purpose: _text(component['purpose']),
        ),
    ],
    talkingPoints: _strings(row['talking_points']),
    filesRead: _strings(row['files_read']),
    analyzedAt: _time(row['created_at']),
  );

  // -- Profile --------------------------------------------------------------

  static UserProfile profile(JsonMap row) => UserProfile(
    fullName: _text(row['full_name']),
    targetRole: _text(row['target_role']),
    college: _text(row['college']),
    degree: row['degree'] as String?,
    branch: _text(row['branch']),
    academicYear: row['academic_year'] as String?,
    graduationYear: row['graduation_year'] as int?,
    skills: _strings(row['skills']),
    introduction: _text(row['introduction']),
  );

  static JsonMap profileRow(UserProfile profile, String userId) => {
    'user_id': userId,
    'full_name': profile.fullName,
    'target_role': profile.targetRole,
    'college': profile.college,
    'degree': profile.degree,
    'branch': profile.branch,
    'academic_year': profile.academicYear,
    'graduation_year': profile.graduationYear,
    'skills': profile.skills,
    'introduction': profile.introduction,
  };
}
