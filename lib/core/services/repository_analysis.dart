/// A part of an analysed codebase and what it does.
class RepositoryComponent {
  const RepositoryComponent({required this.path, required this.purpose});

  final String path;
  final String purpose;
}

/// Stored analysis of one public GitHub repository.
class RepositoryAnalysis {
  const RepositoryAnalysis({
    required this.id,
    required this.fullName,
    required this.url,
    required this.summary,
    required this.stack,
    required this.components,
    required this.talkingPoints,
    required this.filesRead,
    required this.analyzedAt,
  });

  final String id;

  /// `owner/name`
  final String fullName;
  final String url;
  final String summary;
  final List<String> stack;
  final List<RepositoryComponent> components;
  final List<String> talkingPoints;

  /// Files the analysis is based on; the rest of the code was not read.
  final List<String> filesRead;
  final DateTime analyzedAt;
}

/// Contract for analysing the candidate's own repositories.
abstract interface class RepositoryAnalysisRepository {
  /// Whether analysis is unavailable because the app runs in demo mode.
  bool get isDemo;

  Future<RepositoryAnalysis?> fetchLatest();

  Future<RepositoryAnalysis> analyze(String url);

  Future<void> remove(String id);
}
