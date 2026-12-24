import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/config/app_constants.dart';
import '../../../../core/services/profile_repository.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/widgets/voxora_avatar.dart';
import '../../../../core/widgets/voxora_badge.dart';
import '../../../../core/widgets/voxora_card.dart';
import '../../../../core/widgets/voxora_section_header.dart';

/// Read-only view of a saved [UserProfile].
class ProfileDetails extends StatelessWidget {
  const ProfileDetails({super.key, required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _IdentityCard(profile: profile),
        const SizedBox(height: VoxoraSpacing.md),
        _AcademicCard(profile: profile),
        const SizedBox(height: VoxoraSpacing.md),
        _SkillsCard(skills: profile.skills),
        const SizedBox(height: VoxoraSpacing.md),
        const _ResumeLinkCard(),
        const SizedBox(height: VoxoraSpacing.md),
      ],
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              VoxoraAvatar(initials: profile.initials, size: 56),
              const SizedBox(width: VoxoraSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: VoxoraTypography.headlineMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.targetRole.isEmpty
                          ? 'No target role yet'
                          : profile.targetRole,
                      style: VoxoraTypography.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (profile.introduction.isNotEmpty) ...[
            const SizedBox(height: VoxoraSpacing.md),
            Text(profile.introduction, style: VoxoraTypography.bodyLarge),
          ],
        ],
      ),
    );
  }
}

class _AcademicCard extends StatelessWidget {
  const _AcademicCard({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      if (profile.college.isNotEmpty)
        ('College or university', profile.college),
      if (profile.degree case final degree?) ('Degree', degree),
      if (profile.branch.isNotEmpty) ('Specialization', profile.branch),
      if (profile.academicYear case final year?) ('Academic year', year),
      if (profile.graduationYear case final year?) ('Graduation year', '$year'),
    ];

    return VoxoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const VoxoraSectionHeader(title: 'Academic background'),
          const SizedBox(height: VoxoraSpacing.sm),
          if (!profile.hasAcademicDetails)
            const Text(
              'No academic details added.',
              style: VoxoraTypography.bodyMedium,
            ),
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: VoxoraSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(label, style: VoxoraTypography.bodyMedium),
                  ),
                  const SizedBox(width: VoxoraSpacing.sm),
                  Expanded(
                    flex: 3,
                    child: Text(
                      value,
                      style: VoxoraTypography.bodyMedium.copyWith(
                        color: VoxoraColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SkillsCard extends StatelessWidget {
  const _SkillsCard({required this.skills});

  final List<String> skills;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const VoxoraSectionHeader(title: 'Skills & technologies'),
          const SizedBox(height: VoxoraSpacing.sm),
          if (skills.isEmpty)
            const Text('No skills added.', style: VoxoraTypography.bodyMedium)
          else
            Wrap(
              spacing: VoxoraSpacing.xs,
              runSpacing: VoxoraSpacing.xs,
              children: [for (final skill in skills) VoxoraBadge(label: skill)],
            ),
        ],
      ),
    );
  }
}

class _ResumeLinkCard extends StatelessWidget {
  const _ResumeLinkCard();

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      level: VoxoraSurfaceLevel.surface,
      onTap: () => context.push(AppRoutes.resume),
      child: Row(
        children: [
          const Icon(
            LucideIcons.fileText,
            size: 18,
            color: VoxoraColors.textSecondary,
          ),
          const SizedBox(width: VoxoraSpacing.sm),
          Expanded(
            child: Text(
              'Manage resume',
              style: VoxoraTypography.titleMedium.copyWith(fontSize: 14),
            ),
          ),
          const Icon(
            LucideIcons.chevronRight,
            size: 16,
            color: VoxoraColors.textMuted,
          ),
        ],
      ),
    );
  }
}
