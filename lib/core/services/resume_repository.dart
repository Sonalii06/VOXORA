import 'dart:typed_data';

import 'interview_models.dart';

/// Parsed resume metadata along with extracted skills and project highlights.
class ResumeDocumentDetails {
  const ResumeDocumentDetails({
    required this.profile,
    required this.skills,
    required this.projects,
    this.education = const [],
    this.experience = const [],
  });

  final ResumeProfile profile;
  final List<String> skills;
  final List<ResumeProjectHighlight> projects;

  /// One line per qualification.
  final List<String> education;
  final List<ResumeProjectHighlight> experience;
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

/// A resume problem with a message that is safe to show.
class ResumeException implements Exception {
  const ResumeException(this.message);

  final String message;

  @override
  String toString() => 'ResumeException: $message';
}

/// Contract for uploading, parsing, and removing candidate resumes.
///
/// Presentation layers talk only to this interface so a real file picker
/// and parsing API can replace the mock implementation later.
abstract interface class ResumeRepository {
  /// Whether uploads are simulated and always produce sample content.
  bool get isDemo;

  Future<ResumeDocumentDetails?> fetchActiveResume();

  Future<ResumeDocumentDetails> uploadResume({
    required String fileName,
    required int fileSizeKb,
    required String roleTarget,
    Uint8List? bytes,
  });

  Future<void> removeResume();
}
