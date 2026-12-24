import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/interview_models.dart';
import 'session_history_controller.dart';

/// Current time source, overridable so weekly activity is testable.
final performanceClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Analytics shared by Overview and Performance, recomputed whenever session
/// records change.
final performanceAnalyticsProvider = Provider<AsyncValue<PerformanceAnalytics>>(
  (ref) {
    final now = ref.watch(performanceClockProvider);
    return ref
        .watch(sessionRecordsProvider)
        .whenData(
          (sessions) => PerformanceAnalytics.fromSessions(sessions, now: now()),
        );
  },
);

/// Average score for one rubric label across every session that used it.
class DimensionScore {
  const DimensionScore({
    required this.label,
    required this.average,
    required this.sessionCount,
  });

  final String label;
  final double average;
  final int sessionCount;
}

/// Average score for one interview type.
class ModeScore {
  const ModeScore({
    required this.mode,
    required this.average,
    required this.sessionCount,
  });

  final InterviewMode mode;
  final double average;
  final int sessionCount;
}

/// Number of sessions finished in the week starting on [weekStart] (Monday).
class WeeklyActivity {
  const WeeklyActivity({required this.weekStart, required this.sessionCount});

  final DateTime weekStart;
  final int sessionCount;
}

/// A piece of evaluator feedback linked back to the session it came from.
class SessionNote {
  const SessionNote({required this.text, required this.session});

  final String text;
  final InterviewSessionRecord session;
}

/// Performance metrics derived exclusively from recorded sessions.
class PerformanceAnalytics {
  const PerformanceAnalytics._({
    required this.sessions,
    required this.completedCount,
    required this.averageScore,
    required this.bestScore,
    required this.latestDelta,
    required this.totalPractice,
    required this.dimensions,
    required this.modes,
    required this.weeklyActivity,
    required this.strengthNotes,
    required this.improvementNotes,
  });

  factory PerformanceAnalytics.fromSessions(
    List<InterviewSessionRecord> records, {
    required DateTime now,
  }) {
    // Unfinished and unevaluated interviews have no score to analyse.
    final sessions = [
      for (final record in records)
        if (record.isScored) record,
    ]..sort((a, b) => a.completedAt.compareTo(b.completedAt));
    final scores = [for (final session in sessions) session.overallScore!];

    return PerformanceAnalytics._(
      sessions: List.unmodifiable(sessions),
      completedCount: sessions
          .where((session) => session.status == SessionStatus.completed)
          .length,
      averageScore: scores.isEmpty ? null : _mean(scores),
      bestScore: scores.isEmpty
          ? null
          : scores.reduce((best, score) => score > best ? score : best),
      latestDelta: scores.length < 2
          ? null
          : scores.last - _mean(scores.sublist(0, scores.length - 1)),
      totalPractice: sessions.fold(
        Duration.zero,
        (total, session) => total + session.duration,
      ),
      dimensions: _dimensionScores(sessions),
      modes: _modeScores(sessions),
      weeklyActivity: _weeklyActivity(sessions, now),
      strengthNotes: _recentNotes(sessions, (session) => session.strengths),
      improvementNotes: _recentNotes(
        sessions,
        (session) => session.improvements,
      ),
    );
  }

  static const int activityWeeks = 6;
  static const int _maxNotes = 3;
  static const int _maxHighlights = 2;

  /// Evaluated sessions ordered from oldest to newest.
  final List<InterviewSessionRecord> sessions;

  /// Sessions in which every planned question was answered.
  final int completedCount;
  final double? averageScore;
  final int? bestScore;

  /// Latest score minus the average of all earlier sessions, in points.
  final double? latestDelta;
  final Duration totalPractice;

  /// Rubric averages from strongest to weakest.
  final List<DimensionScore> dimensions;
  final List<ModeScore> modes;

  /// The last [activityWeeks] weeks, oldest first, including empty weeks.
  final List<WeeklyActivity> weeklyActivity;
  final List<SessionNote> strengthNotes;
  final List<SessionNote> improvementNotes;

  bool get isEmpty => sessions.isEmpty;

  /// Highlights never overlap: each side takes at most half the dimensions.
  int get _highlightCount {
    final half = dimensions.length ~/ 2;
    return half < _maxHighlights ? half : _maxHighlights;
  }

  List<DimensionScore> get strongest =>
      dimensions.take(_highlightCount).toList(growable: false);

  /// Weakest dimensions, lowest first.
  List<DimensionScore> get weakest =>
      dimensions.reversed.take(_highlightCount).toList(growable: false);

  static double _mean(List<int> values) =>
      values.fold<int>(0, (sum, value) => sum + value) / values.length;

  static List<DimensionScore> _dimensionScores(
    List<InterviewSessionRecord> sessions,
  ) {
    final scoresByLabel = <String, List<int>>{};
    for (final session in sessions) {
      for (final criterion in session.rubric) {
        scoresByLabel
            .putIfAbsent(criterion.label, () => [])
            .add(criterion.score);
      }
    }
    return [
      for (final MapEntry(key: label, value: scores) in scoresByLabel.entries)
        DimensionScore(
          label: label,
          average: _mean(scores),
          sessionCount: scores.length,
        ),
    ]..sort((a, b) => b.average.compareTo(a.average));
  }

  static List<ModeScore> _modeScores(List<InterviewSessionRecord> sessions) {
    final scoresByMode = <InterviewMode, List<int>>{};
    for (final session in sessions) {
      scoresByMode
          .putIfAbsent(session.mode, () => [])
          .add(session.overallScore!);
    }
    return [
      for (final mode in InterviewMode.values)
        if (scoresByMode[mode] case final scores?)
          ModeScore(
            mode: mode,
            average: _mean(scores),
            sessionCount: scores.length,
          ),
    ];
  }

  static DateTime _weekStart(DateTime date) =>
      DateTime(date.year, date.month, date.day - (date.weekday - 1));

  static List<WeeklyActivity> _weeklyActivity(
    List<InterviewSessionRecord> sessions,
    DateTime now,
  ) {
    final countByWeek = <DateTime, int>{};
    for (final session in sessions) {
      final week = _weekStart(session.completedAt);
      countByWeek[week] = (countByWeek[week] ?? 0) + 1;
    }
    final currentWeek = _weekStart(now);
    return [
      for (var weeksAgo = activityWeeks - 1; weeksAgo >= 0; weeksAgo--)
        _activityFor(
          DateTime(
            currentWeek.year,
            currentWeek.month,
            currentWeek.day - weeksAgo * 7,
          ),
          countByWeek,
        ),
    ];
  }

  static WeeklyActivity _activityFor(
    DateTime weekStart,
    Map<DateTime, int> countByWeek,
  ) => WeeklyActivity(
    weekStart: weekStart,
    sessionCount: countByWeek[weekStart] ?? 0,
  );

  static List<SessionNote> _recentNotes(
    List<InterviewSessionRecord> sessions,
    List<String> Function(InterviewSessionRecord session) notesOf,
  ) {
    return [
      for (final session in sessions.reversed)
        for (final text in notesOf(session))
          SessionNote(text: text, session: session),
    ].take(_maxNotes).toList(growable: false);
  }
}
