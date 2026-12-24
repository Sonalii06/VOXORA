import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/interview_models.dart';
import '../../../core/state/session_history_controller.dart';

/// Status choices offered by the history filter.
enum HistoryStatusFilter {
  all('All statuses', null),
  completed('Completed', SessionStatus.completed),
  partial('Partial', SessionStatus.partial),
  inProgress('In progress', SessionStatus.inProgress),
  notScored('Not scored', SessionStatus.notScored);

  const HistoryStatusFilter(this.label, this.status);

  final String label;
  final SessionStatus? status;
}

/// Orderings offered by the history sort menu.
enum HistorySort {
  newest('Newest first'),
  oldest('Oldest first'),
  highestScore('Highest score'),
  lowestScore('Lowest score');

  const HistorySort(this.label);

  final String label;
}

/// Active search, filter, and sort selections for Screen 09.
class HistoryFilter {
  const HistoryFilter({
    this.query = '',
    this.mode,
    this.status = HistoryStatusFilter.all,
    this.sort = HistorySort.newest,
  });

  final String query;

  /// Interview type to show, or `null` for every type.
  final InterviewMode? mode;
  final HistoryStatusFilter status;
  final HistorySort sort;

  /// Whether any selection can hide sessions. Sorting never does.
  bool get isNarrowing =>
      query.trim().isNotEmpty ||
      mode != null ||
      status != HistoryStatusFilter.all;

  /// Returns the matching [sessions] in the selected order.
  List<InterviewSessionRecord> apply(List<InterviewSessionRecord> sessions) {
    final needle = query.trim().toLowerCase();
    return sessions.where((session) {
      if (mode != null && session.mode != mode) return false;
      if (status.status != null && session.status != status.status) {
        return false;
      }
      return needle.isEmpty ||
          session.topic.toLowerCase().contains(needle) ||
          session.id.toLowerCase().contains(needle) ||
          session.mode.title.toLowerCase().contains(needle) ||
          session.difficulty.label.toLowerCase().contains(needle);
    }).toList()..sort(_compare);
  }

  int _compare(InterviewSessionRecord a, InterviewSessionRecord b) {
    final newestFirst = b.completedAt.compareTo(a.completedAt);
    final (scoreA, scoreB) = (a.overallScore, b.overallScore);
    if (sort == HistorySort.highestScore || sort == HistorySort.lowestScore) {
      // Unscored sessions go last in either direction.
      if (scoreA == null || scoreB == null) {
        if (scoreA == scoreB) return newestFirst;
        return scoreA == null ? 1 : -1;
      }
    }
    final byScore = (scoreA ?? 0).compareTo(scoreB ?? 0);
    return switch (sort) {
      HistorySort.newest => newestFirst,
      HistorySort.oldest => -newestFirst,
      HistorySort.highestScore => byScore == 0 ? newestFirst : -byScore,
      HistorySort.lowestScore => byScore == 0 ? newestFirst : byScore,
    };
  }
}

final historyFilterProvider =
    NotifierProvider<HistoryFilterController, HistoryFilter>(
      HistoryFilterController.new,
    );

/// Sessions matching the active filter, with load and error states intact.
final filteredSessionsProvider =
    Provider<AsyncValue<List<InterviewSessionRecord>>>((ref) {
      final filter = ref.watch(historyFilterProvider);
      return ref.watch(sessionRecordsProvider).whenData(filter.apply);
    });

/// Controller for the history search, filter, and sort selections.
class HistoryFilterController extends Notifier<HistoryFilter> {
  @override
  HistoryFilter build() => const HistoryFilter();

  void search(String query) => _set(query: query);

  void selectMode(InterviewMode? mode) => state = HistoryFilter(
    query: state.query,
    mode: mode,
    status: state.status,
    sort: state.sort,
  );

  void selectStatus(HistoryStatusFilter status) => _set(status: status);

  void selectSort(HistorySort sort) => _set(sort: sort);

  /// Clears search and filters while keeping the chosen sort order.
  void clear() => state = HistoryFilter(sort: state.sort);

  void _set({String? query, HistoryStatusFilter? status, HistorySort? sort}) {
    state = HistoryFilter(
      query: query ?? state.query,
      mode: state.mode,
      status: status ?? state.status,
      sort: sort ?? state.sort,
    );
  }
}
