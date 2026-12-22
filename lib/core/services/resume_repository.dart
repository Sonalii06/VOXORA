import 'interview_models.dart';

/// Parsed resume metadata along with extracted skills and project highlights.
class ResumeDocumentDetails {
  const ResumeDocumentDetails({
    required this.profile,
    required this.skills,
    required this.projects,
  });

  final ResumeProfile profile;
  final List<String> skills;
  final List<ResumeProjectHighlight> projects;
}

/// Concise project entry extracted from a candidate resume.
class ResumeProjectHighlight {
  const ResumeProjectHighlight({
    required this.title,
    required this.stack,
    required this.summary,
  });

  final String title;
  final String stack;
  final String summary;
}

/// Contract for uploading, parsing, and removing candidate resumes.
///
/// Presentation layers talk only to this interface so a real file picker
/// and parsing API can replace the mock implementation later.
abstract interface class ResumeRepository {
  Future<ResumeDocumentDetails?> fetchActiveResume();

  Future<ResumeDocumentDetails> uploadResume({
    required String fileName,
    required int fileSizeKb,
    required String roleTarget,
  });

  Future<void> removeResume();
}
