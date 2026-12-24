import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/mock/mock_services.dart';
import '../../../core/services/repository_analysis.dart';

/// The repository that project-defence interviews ask about, if any.
final activeRepositoryProvider =
    AsyncNotifierProvider<RepositoryController, RepositoryAnalysis?>(
      RepositoryController.new,
      retry: (retryCount, error) => null,
    );

class RepositoryController extends AsyncNotifier<RepositoryAnalysis?> {
  @override
  Future<RepositoryAnalysis?> build() =>
      ref.watch(repositoryAnalysisRepositoryProvider).fetchLatest();

  /// Throws when the analysis fails, leaving the previous one in place.
  Future<void> analyze(String url) async {
    final analysis = await ref
        .read(repositoryAnalysisRepositoryProvider)
        .analyze(url);
    if (ref.mounted) state = AsyncData(analysis);
  }

  Future<void> remove() async {
    final current = state.value;
    if (current == null) return;
    await ref.read(repositoryAnalysisRepositoryProvider).remove(current.id);
    if (ref.mounted) state = const AsyncData(null);
  }
}
