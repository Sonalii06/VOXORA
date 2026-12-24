import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/mock/mock_services.dart';
import '../../../core/mock/sample_data.dart';
import '../../../core/services/interview_models.dart';
import '../../../core/services/resume_picker.dart';
import '../../../core/services/resume_repository.dart';

/// View lifecycle phase for Screen 14 (Resume Upload).
enum ResumeUploadPhase { loading, ready, uploading, empty, error }

/// Immutable state for resume upload, parsing, and extracted context.
class ResumeUploadState {
  const ResumeUploadState({
    required this.phase,
    required this.roleTarget,
    this.details,
    this.errorMessage,
    this.uploadProgress = 0,
    this.uploadStage = '',
  });

  final ResumeUploadPhase phase;
  final String roleTarget;
  final ResumeDocumentDetails? details;
  final String? errorMessage;
  final double uploadProgress;
  final String uploadStage;

  bool get hasResume => details != null;

  ResumeUploadState copyWith({
    ResumeUploadPhase? phase,
    String? roleTarget,
    ResumeDocumentDetails? details,
    bool clearDetails = false,
    String? errorMessage,
    bool clearError = false,
    double? uploadProgress,
    String? uploadStage,
  }) {
    return ResumeUploadState(
      phase: phase ?? this.phase,
      roleTarget: roleTarget ?? this.roleTarget,
      details: clearDetails ? null : (details ?? this.details),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      uploadProgress: uploadProgress ?? this.uploadProgress,
      uploadStage: uploadStage ?? this.uploadStage,
    );
  }
}

final resumeUploadProvider =
    NotifierProvider<ResumeUploadController, ResumeUploadState>(
      ResumeUploadController.new,
    );

/// Metadata of the active resume, or `null` when there is none.
final activeResumeProvider = Provider<ResumeProfile?>(
  (ref) => ref.watch(resumeUploadProvider).details?.profile,
);

/// Controller driving resume load, simulated upload/parsing, removal, and errors.
class ResumeUploadController extends Notifier<ResumeUploadState> {
  @override
  ResumeUploadState build() {
    ref.watch(resumeRepositoryProvider);
    Future<void>.microtask(load);
    return ResumeUploadState(
      phase: ResumeUploadPhase.loading,
      roleTarget: VoxoraSampleData.resumeRolePresets.first,
    );
  }

  Future<void> load() async {
    state = state.copyWith(
      phase: ResumeUploadPhase.loading,
      clearError: true,
    );
    try {
      final repo = ref.read(resumeRepositoryProvider);
      final details = await repo.fetchActiveResume();
      if (details == null) {
        state = state.copyWith(
          phase: ResumeUploadPhase.empty,
          clearDetails: true,
        );
      } else {
        state = state.copyWith(
          phase: ResumeUploadPhase.ready,
          details: details,
          roleTarget: details.profile.roleTarget ?? state.roleTarget,
        );
      }
    } catch (_) {
      state = state.copyWith(
        phase: ResumeUploadPhase.error,
        errorMessage: 'Could not load your active resume. Try again.',
      );
    }
  }

  void updateRoleTarget(String role) {
    final trimmed = role.trim();
    if (trimmed.isEmpty) return;
    state = state.copyWith(roleTarget: trimmed);
  }

  /// Lets the user choose a PDF, then uploads and analyses it.
  Future<void> pickAndUpload() async {
    final PickedDocument? file;
    try {
      file = await ref.read(resumePickerProvider)();
    } on ResumeException catch (error) {
      _fail(error.message);
      return;
    } catch (_) {
      _fail('That file could not be opened. Try another PDF.');
      return;
    }
    if (file == null) return;
    if (file.bytes.length > _maxBytes) {
      _fail('Resumes must be 5 MB or smaller.');
      return;
    }
    state = state.copyWith(
      phase: ResumeUploadPhase.uploading,
      uploadStage: 'Uploading and reading your resume…',
      clearError: true,
    );
    try {
      final uploaded = await ref
          .read(resumeRepositoryProvider)
          .uploadResume(
            fileName: file.name,
            fileSizeKb: (file.bytes.length / 1024).ceil(),
            roleTarget: state.roleTarget,
            bytes: file.bytes,
          );
      state = state.copyWith(
        phase: ResumeUploadPhase.ready,
        details: uploaded,
      );
      ref.invalidate(dashboardOverviewProvider);
    } on ResumeException catch (error) {
      _fail(error.message);
    } catch (_) {
      _fail('Your resume could not be uploaded. Try again.');
    }
  }

  static const int _maxBytes = 5 * 1024 * 1024;

  void _fail(String message) => state = state.copyWith(
    phase: ResumeUploadPhase.error,
    errorMessage: message,
  );

  Future<void> simulateUpload({
    String fileName = 'Sample_Resume_v2.pdf',
    int fileSizeKb = 312,
  }) async {
    state = state.copyWith(
      phase: ResumeUploadPhase.uploading,
      uploadProgress: 0.35,
      uploadStage: 'Reading PDF pages...',
      clearError: true,
    );
    try {
      final repo = ref.read(resumeRepositoryProvider);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      state = state.copyWith(
        uploadProgress: 0.72,
        uploadStage: 'Extracting skills and projects...',
      );
      final uploaded = await repo.uploadResume(
        fileName: fileName,
        fileSizeKb: fileSizeKb,
        roleTarget: state.roleTarget,
      );
      state = state.copyWith(
        phase: ResumeUploadPhase.ready,
        details: uploaded,
        uploadProgress: 1.0,
        uploadStage: 'Completed',
      );
      ref.invalidate(dashboardOverviewProvider);
    } catch (_) {
      state = state.copyWith(
        phase: ResumeUploadPhase.error,
        errorMessage: 'Resume parsing failed. Ensure it is a text-based PDF under 5 MB.',
      );
    }
  }

  Future<void> remove() async {
    try {
      await ref.read(resumeRepositoryProvider).removeResume();
      state = state.copyWith(
        phase: ResumeUploadPhase.empty,
        clearDetails: true,
        clearError: true,
      );
      ref.invalidate(dashboardOverviewProvider);
    } catch (_) {
      state = state.copyWith(
        phase: ResumeUploadPhase.error,
        errorMessage: 'Could not remove the resume. Please try again.',
      );
    }
  }

  void triggerSimulatedError() {
    state = state.copyWith(
      phase: ResumeUploadPhase.error,
      errorMessage:
          'Simulated parse error: encrypted or image-only PDFs cannot be indexed.',
    );
  }
}
