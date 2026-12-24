import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/mock/mock_services.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/widgets/voxora_button.dart';
import '../../../../core/widgets/voxora_feedback.dart';
import '../../application/profile_validators.dart';

/// Adds and removes skills, optionally importing them from the active resume.
class ProfileSkillsEditor extends ConsumerStatefulWidget {
  const ProfileSkillsEditor({
    super.key,
    required this.skills,
    required this.onChanged,
  });

  final List<String> skills;
  final ValueChanged<List<String>> onChanged;

  @override
  ConsumerState<ProfileSkillsEditor> createState() =>
      _ProfileSkillsEditorState();
}

class _ProfileSkillsEditorState extends ConsumerState<ProfileSkillsEditor> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String? _error;
  bool _importing = false;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _add() {
    final error = ProfileValidators.newSkill(_controller.text, widget.skills);
    setState(() => _error = error);
    if (error != null) return;
    widget.onChanged([...widget.skills, _controller.text.trim()]);
    _controller.clear();
    _focusNode.requestFocus();
  }

  void _remove(String skill) {
    setState(() => _error = null);
    widget.onChanged([
      for (final existing in widget.skills)
        if (existing != skill) existing,
    ]);
  }

  Future<void> _importFromResume() async {
    setState(() {
      _importing = true;
      _error = null;
    });
    try {
      final resume = await ref
          .read(resumeRepositoryProvider)
          .fetchActiveResume();
      if (!mounted) return;
      if (resume == null) {
        showVoxoraMessage(context, 'Upload a resume first to import skills.');
        return;
      }
      if (resume.profile.isSample) {
        // Demo skills must never end up in a real, saved profile.
        showVoxoraMessage(
          context,
          'Only a sample resume is available, so there is nothing of yours to '
          'import.',
        );
        return;
      }
      final merged = [...widget.skills];
      for (final skill in resume.skills) {
        if (ProfileValidators.newSkill(skill, merged) == null) {
          merged.add(skill.trim());
        }
      }
      final added = merged.length - widget.skills.length;
      if (added > 0) widget.onChanged(merged);
      showVoxoraMessage(
        context,
        added == 0
            ? 'No new skills found in ${resume.profile.fileName}'
            : 'Added $added ${added == 1 ? 'skill' : 'skills'} from '
                  '${resume.profile.fileName}',
      );
    } catch (_) {
      if (mounted) {
        showVoxoraMessage(context, 'Could not read your resume. Try again.');
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.skills.isNotEmpty) ...[
          Wrap(
            spacing: VoxoraSpacing.xs,
            runSpacing: VoxoraSpacing.xs,
            children: [
              for (final skill in widget.skills)
                _RemovableSkill(label: skill, onRemove: () => _remove(skill)),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.sm),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('profile-skill-input'),
                controller: _controller,
                focusNode: _focusNode,
                style: VoxoraTypography.bodyLarge,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _add(),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  hintText: 'Add a skill',
                  errorText: _error,
                ),
              ),
            ),
            const SizedBox(width: VoxoraSpacing.xs),
            VoxoraButton(
              label: 'Add',
              variant: VoxoraButtonVariant.secondary,
              onPressed: _add,
            ),
          ],
        ),
        const SizedBox(height: VoxoraSpacing.xs),
        Align(
          alignment: Alignment.centerLeft,
          child: VoxoraButton(
            label: 'Import from resume',
            icon: LucideIcons.fileText,
            variant: VoxoraButtonVariant.ghost,
            onPressed: _importing ? null : _importFromResume,
          ),
        ),
      ],
    );
  }
}

class _RemovableSkill extends StatelessWidget {
  const _RemovableSkill({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Remove $label',
      child: Material(
        color: VoxoraColors.surface,
        shape: const StadiumBorder(
          side: BorderSide(
            color: VoxoraColors.border,
            width: VoxoraSpacing.borderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onRemove,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: VoxoraSpacing.sm,
              vertical: VoxoraSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VoxoraTypography.labelMedium,
                  ),
                ),
                const SizedBox(width: VoxoraSpacing.xxs),
                const Icon(
                  LucideIcons.x,
                  size: 12,
                  color: VoxoraColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
