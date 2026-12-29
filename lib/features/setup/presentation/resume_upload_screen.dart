import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/mock/sample_data.dart';
import '../../../core/mock/mock_services.dart';
import '../../../core/services/resume_repository.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/voxora_badge.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_card.dart';
import '../../../core/widgets/voxora_empty_state.dart';
import '../../../core/widgets/voxora_notice.dart';
import '../../../core/widgets/voxora_section_header.dart';
import '../application/resume_upload_controller.dart';
import '../../../core/widgets/voxora_page.dart';

/// Screen 14 — Resume Upload & Parsed Context Review.
class ResumeUploadScreen extends ConsumerStatefulWidget {
  const ResumeUploadScreen({super.key});

  @override
  ConsumerState<ResumeUploadScreen> createState() => _ResumeUploadScreenState();
}

class _ResumeUploadScreenState extends ConsumerState<ResumeUploadScreen> {
  final TextEditingController _roleController = TextEditingController();
  bool _roleSynced = false;

  @override
  void dispose() {
    _roleController.dispose();
    super.dispose();
  }

  void _syncRoleField(String role) {
    if (!_roleSynced && role.isNotEmpty) {
      _roleSynced = true;
      _roleController.text = role;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(resumeUploadProvider);
    final controller = ref.read(resumeUploadProvider.notifier);
    final isDemo = ref.watch(resumeRepositoryProvider).isDemo;
    void upload() =>
        isDemo ? controller.simulateUpload() : controller.pickAndUpload();

    if (state.phase == ResumeUploadPhase.ready ||
        state.phase == ResumeUploadPhase.empty) {
      _syncRoleField(state.roleTarget);
    }

    return Scaffold(
      backgroundColor: VoxoraColors.background,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          tooltip: 'Back',
        ),
        title: const Text('Resume Upload', style: VoxoraTypography.titleLarge),
      ),
      body: VoxoraPageBody(
        child: switch (state.phase) {
          ResumeUploadPhase.loading => const _ResumeLoadingView(),
          ResumeUploadPhase.error => _ResumeErrorView(
            message:
                state.errorMessage ?? 'Something went wrong while parsing.',
            onRetry: controller.load,
            onUploadNew: upload,
          ),
          ResumeUploadPhase.uploading => _ResumeUploadingView(
            progress: isDemo ? state.uploadProgress : null,
            stage: state.uploadStage,
          ),
          ResumeUploadPhase.empty || ResumeUploadPhase.ready => ListView(
            padding: VoxoraSpacing.screenInsets,
            children: [
              Text(
                'Tailor questions to your resume',
                style: VoxoraTypography.headlineMedium,
              ),
              const SizedBox(height: VoxoraSpacing.xxs),
              Text(
                'VOXORA extracts skills and project claims for realistic viva and SDE probing.',
                style: VoxoraTypography.bodyMedium,
              ),
              const SizedBox(height: VoxoraSpacing.lg),

              if (state.details?.profile.isSample ?? false) ...[
                const VoxoraNotice(
                  message:
                      'This is a sample resume, not yours. Upload is simulated, '
                      'so none of your files are read.',
                ),
                const SizedBox(height: VoxoraSpacing.md),
              ],
              if (state.details != null) ...[
                _ActiveResumeCard(
                  details: state.details!,
                  onReplace: upload,
                  onRemove: controller.remove,
                ),
                const SizedBox(height: VoxoraSpacing.lg),
              ],

              _UploadDropzoneCard(
                compact: state.details != null,
                isDemo: isDemo,
                onUpload: upload,
                onSimulateError: controller.triggerSimulatedError,
              ),
              const SizedBox(height: VoxoraSpacing.xl),

              // Target Role
              const VoxoraSectionHeader(
                title: 'Target role',
                subtitle: 'Calibrates follow-up rigor and rubric focus',
              ),
              const SizedBox(height: VoxoraSpacing.sm),
              TextField(
                controller: _roleController,
                style: VoxoraTypography.bodyLarge,
                onChanged: controller.updateRoleTarget,
                decoration: const InputDecoration(
                  hintText: 'e.g., SDE-1 / Backend Intern',
                  prefixIcon: Icon(LucideIcons.briefcase, size: 16),
                ),
              ),
              const SizedBox(height: VoxoraSpacing.sm),
              Wrap(
                spacing: VoxoraSpacing.xs,
                runSpacing: VoxoraSpacing.xs,
                children: [
                  for (final preset in VoxoraSampleData.resumeRolePresets)
                    _RolePresetChip(
                      label: preset,
                      selected: state.roleTarget == preset,
                      onTap: () {
                        _roleController.text = preset;
                        controller.updateRoleTarget(preset);
                      },
                    ),
                ],
              ),

              if (state.details != null) ...[
                const SizedBox(height: VoxoraSpacing.xl),
                VoxoraSectionHeader(
                  title: 'Detected skills',
                  subtitle: state.details!.profile.isSample
                      ? 'From the sample resume'
                      : 'Indexed from your latest document',
                  trailing: VoxoraBadge(
                    label: '${state.details!.skills.length}',
                    tone: VoxoraBadgeTone.accent,
                    mono: true,
                  ),
                ),
                const SizedBox(height: VoxoraSpacing.sm),
                VoxoraCard(
                  level: VoxoraSurfaceLevel.surface,
                  padding: const EdgeInsets.all(VoxoraSpacing.sm),
                  child: Wrap(
                    spacing: VoxoraSpacing.xs,
                    runSpacing: VoxoraSpacing.xs,
                    children: [
                      for (final skill in state.details!.skills)
                        VoxoraBadge(label: skill),
                    ],
                  ),
                ),
                const SizedBox(height: VoxoraSpacing.xl),
                VoxoraSectionHeader(
                  title: 'Detected projects',
                  subtitle: state.details!.profile.isSample
                      ? 'From the sample resume'
                      : 'Used for architecture & trade-off follow-ups',
                  trailing: VoxoraBadge(
                    label: '${state.details!.projects.length}',
                    mono: true,
                  ),
                ),
                const SizedBox(height: VoxoraSpacing.sm),
                for (var i = 0; i < state.details!.projects.length; i++) ...[
                  _ProjectHighlightCard(project: state.details!.projects[i]),
                  if (i < state.details!.projects.length - 1)
                    const SizedBox(height: VoxoraSpacing.xs),
                ],
                if (state.details!.experience.isNotEmpty) ...[
                  const SizedBox(height: VoxoraSpacing.xl),
                  const VoxoraSectionHeader(title: 'Experience'),
                  const SizedBox(height: VoxoraSpacing.sm),
                  for (final job in state.details!.experience)
                    _ProjectHighlightCard(project: job),
                ],
                if (state.details!.education.isNotEmpty) ...[
                  const SizedBox(height: VoxoraSpacing.xl),
                  const VoxoraSectionHeader(title: 'Education'),
                  for (final entry in state.details!.education)
                    Padding(
                      padding: const EdgeInsets.only(top: VoxoraSpacing.sm),
                      child: Text(entry, style: VoxoraTypography.bodyMedium),
                    ),
                ],
              ],

              const SizedBox(height: VoxoraSpacing.xl),
              VoxoraButton(
                label: state.details != null
                    ? 'Save & continue'
                    : 'Continue without resume',
                icon: LucideIcons.check,
                variant: state.details != null
                    ? VoxoraButtonVariant.primary
                    : VoxoraButtonVariant.secondary,
                expand: true,
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: VoxoraColors.card,
                      behavior: SnackBarBehavior.floating,
                      content: Text(
                        switch (state.details?.profile.isSample) {
                          null => 'Continuing without resume context.',
                          true => 'Sample resume kept for demo interviews.',
                          false =>
                            'Resume context saved for upcoming interviews.',
                        },
                        style: VoxoraTypography.bodyMedium.copyWith(
                          color: VoxoraColors.textPrimary,
                        ),
                      ),
                    ),
                  );
                  Navigator.of(context).maybePop();
                },
              ),
              const SizedBox(height: VoxoraSpacing.md),
            ],
          ),
        },
      ),
    );
  }
}

class _ActiveResumeCard extends StatelessWidget {
  const _ActiveResumeCard({
    required this.details,
    required this.onReplace,
    required this.onRemove,
  });

  final ResumeDocumentDetails details;
  final VoidCallback onReplace;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final profile = details.profile;
    return VoxoraCard(
      padding: const EdgeInsets.all(VoxoraSpacing.md),
      borderColor: profile.isSample ? null : VoxoraColors.successBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: VoxoraColors.surface,
                  borderRadius: VoxoraSpacing.borderRadiusSm,
                  border: Border.all(
                    color: VoxoraColors.border,
                    width: VoxoraSpacing.borderWidth,
                  ),
                ),
                child: Icon(
                  profile.isSample
                      ? LucideIcons.fileText
                      : LucideIcons.fileCheck,
                  size: 18,
                  color: profile.isSample
                      ? VoxoraColors.textSecondary
                      : VoxoraColors.success,
                ),
              ),
              const SizedBox(width: VoxoraSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VoxoraTypography.titleMedium.copyWith(
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${VoxoraFormatters.fileSizeKb(profile.fileSizeKb)} · '
                      'Updated ${VoxoraFormatters.shortDate(profile.updatedAt)}',
                      style: VoxoraTypography.monoSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: VoxoraSpacing.xs),
              VoxoraBadge(
                label: profile.isSample ? 'Sample' : 'Ready',
                tone: profile.isSample
                    ? VoxoraBadgeTone.neutral
                    : VoxoraBadgeTone.success,
              ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.sm),
          const Divider(height: 1),
          const SizedBox(height: VoxoraSpacing.sm),
          Row(
            children: [
              Expanded(
                child: VoxoraButton(
                  label: 'Replace',
                  icon: LucideIcons.refreshCw,
                  variant: VoxoraButtonVariant.secondary,
                  onPressed: onReplace,
                ),
              ),
              const SizedBox(width: VoxoraSpacing.xs),
              Expanded(
                child: VoxoraButton(
                  label: 'Remove',
                  icon: LucideIcons.trash2,
                  variant: VoxoraButtonVariant.ghost,
                  onPressed: onRemove,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UploadDropzoneCard extends StatelessWidget {
  const _UploadDropzoneCard({
    required this.compact,
    required this.isDemo,
    required this.onUpload,
    required this.onSimulateError,
  });

  final bool compact;
  final bool isDemo;
  final VoidCallback onUpload;
  final VoidCallback onSimulateError;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      level: VoxoraSurfaceLevel.surface,
      padding: EdgeInsets.all(compact ? VoxoraSpacing.sm : VoxoraSpacing.lg),
      child: Column(
        children: [
          Container(
            width: compact ? 36 : 48,
            height: compact ? 36 : 48,
            decoration: BoxDecoration(
              color: VoxoraColors.card,
              borderRadius: VoxoraSpacing.borderRadiusMd,
              border: Border.all(
                color: VoxoraColors.border,
                width: VoxoraSpacing.borderWidth,
              ),
            ),
            child: Icon(
              LucideIcons.upload,
              size: compact ? 18 : 22,
              color: VoxoraColors.textPrimary,
            ),
          ),
          const SizedBox(height: VoxoraSpacing.sm),
          Text(
            compact
                ? 'Upload a newer version'
                : isDemo
                ? 'Upload PDF or DOCX resume'
                : 'Upload your resume',
            textAlign: TextAlign.center,
            style: VoxoraTypography.titleMedium.copyWith(fontSize: 14.5),
          ),
          const SizedBox(height: VoxoraSpacing.xxs),
          Text(
            isDemo
                ? 'Max 5 MB · Simulated local parsing'
                : 'PDF or Word, up to 5 MB',
            textAlign: TextAlign.center,
            style: VoxoraTypography.monoSmall,
          ),
          const SizedBox(height: VoxoraSpacing.md),
          VoxoraButton(
            label: isDemo
                ? (compact
                      ? 'Upload new PDF (Simulated)'
                      : 'Select PDF (Simulated)')
                : 'Choose file',
            icon: LucideIcons.filePlus,
            variant: compact
                ? VoxoraButtonVariant.secondary
                : VoxoraButtonVariant.primary,
            expand: true,
            onPressed: onUpload,
          ),
          if (isDemo) ...[
            const SizedBox(height: VoxoraSpacing.xs),
            VoxoraButton(
              label: 'Simulate parse error',
              icon: LucideIcons.triangleAlert,
              variant: VoxoraButtonVariant.ghost,
              onPressed: onSimulateError,
            ),
          ],
        ],
      ),
    );
  }
}

class _RolePresetChip extends StatelessWidget {
  const _RolePresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? VoxoraColors.primary : VoxoraColors.background,
      borderRadius: VoxoraSpacing.borderRadiusSm,
      child: InkWell(
        onTap: onTap,
        borderRadius: VoxoraSpacing.borderRadiusSm,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: VoxoraSpacing.md,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            borderRadius: VoxoraSpacing.borderRadiusSm,
            border: Border.all(
              color: selected
                  ? VoxoraColors.primary
                  : VoxoraColors.borderStrong,
              width: VoxoraSpacing.borderWidth,
            ),
          ),
          child: Text(
            label,
            style: VoxoraTypography.labelMedium.copyWith(
              color: selected
                  ? VoxoraColors.onPrimary
                  : VoxoraColors.textPrimary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _ProjectHighlightCard extends StatelessWidget {
  const _ProjectHighlightCard({required this.project});

  final ResumeProjectHighlight project;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      padding: const EdgeInsets.all(VoxoraSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.layers,
                size: 15,
                color: VoxoraColors.primary,
              ),
              const SizedBox(width: VoxoraSpacing.xs),
              Expanded(
                child: Text(
                  project.title,
                  style: VoxoraTypography.titleMedium.copyWith(fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(project.stack, style: VoxoraTypography.monoSmall),
          const SizedBox(height: VoxoraSpacing.xxs),
          Text(
            project.summary,
            style: VoxoraTypography.bodyMedium.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ResumeUploadingView extends StatelessWidget {
  const _ResumeUploadingView({required this.progress, required this.stage});

  /// `null` when the remaining time is unknown.
  final double? progress;
  final String stage;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(VoxoraSpacing.xl),
        child: VoxoraCard(
          padding: const EdgeInsets.all(VoxoraSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                LucideIcons.fileSearch,
                size: 28,
                color: VoxoraColors.primary,
              ),
              const SizedBox(height: VoxoraSpacing.md),
              const Text(
                'Analyzing resume',
                style: VoxoraTypography.titleMedium,
              ),
              const SizedBox(height: VoxoraSpacing.xs),
              Text(stage, style: VoxoraTypography.monoSmall),
              const SizedBox(height: VoxoraSpacing.md),
              ClipRRect(
                borderRadius: VoxoraSpacing.borderRadiusSm,
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: VoxoraColors.surface,
                  valueColor: const AlwaysStoppedAnimation(
                    VoxoraColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: VoxoraSpacing.xs),
              if (progress case final value?)
                Text(
                  VoxoraFormatters.percent(value * 100),
                  style: VoxoraTypography.monoMedium.copyWith(
                    color: VoxoraColors.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumeLoadingView extends StatelessWidget {
  const _ResumeLoadingView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: VoxoraSpacing.screenInsets,
      children: [
        for (final height in [28.0, 120.0, 160.0, 56.0]) ...[
          Container(
            height: height,
            decoration: BoxDecoration(
              color: VoxoraColors.surface,
              borderRadius: VoxoraSpacing.borderRadiusMd,
              border: Border.all(
                color: VoxoraColors.border,
                width: VoxoraSpacing.borderWidth,
              ),
            ),
          ),
          const SizedBox(height: VoxoraSpacing.md),
        ],
      ],
    );
  }
}

class _ResumeErrorView extends StatelessWidget {
  const _ResumeErrorView({
    required this.message,
    required this.onRetry,
    required this.onUploadNew,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onUploadNew;

  @override
  Widget build(BuildContext context) {
    return VoxoraEmptyState(
      icon: LucideIcons.circleAlert,
      title: 'Resume parse failed',
      message: message,
      action: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          VoxoraButton(
            label: 'Upload another PDF',
            icon: LucideIcons.upload,
            onPressed: onUploadNew,
          ),
          const SizedBox(height: VoxoraSpacing.xs),
          VoxoraButton(
            label: 'Reload active resume',
            variant: VoxoraButtonVariant.ghost,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
