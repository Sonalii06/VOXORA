import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/services/profile_repository.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/widgets/voxora_button.dart';
import '../../../../core/widgets/voxora_card.dart';
import '../../../../core/widgets/voxora_feedback.dart';
import '../../../../core/widgets/voxora_notice.dart';
import '../../../../core/widgets/voxora_section_header.dart';
import '../../application/profile_validators.dart';
import 'profile_form_fields.dart';
import 'profile_skills_editor.dart';

/// Editable profile with validation, save, and discard protection.
class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({
    super.key,
    required this.initialProfile,
    required this.onSave,
    required this.onCancel,
    this.cancelLabel = 'Cancel',
  });

  final UserProfile initialProfile;

  /// Persists the profile. A thrown error keeps the form open for a retry.
  final Future<void> Function(UserProfile profile) onSave;
  final VoidCallback onCancel;
  final String cancelLabel;

  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<ProfileForm> {
  static const List<String> _degrees = [
    'B.Tech / B.E.',
    'M.Tech / M.S.',
    'B.Sc. Computer Science',
    'MCA',
    'Other',
  ];
  static const List<String> _academicYears = [
    '1st Year',
    '2nd Year',
    '3rd Year',
    '4th Year (Final)',
    'Graduated',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _name = _controller((p) => p.fullName);
  late final TextEditingController _role = _controller((p) => p.targetRole);
  late final TextEditingController _college = _controller((p) => p.college);
  late final TextEditingController _branch = _controller((p) => p.branch);
  late final TextEditingController _introduction = _controller(
    (p) => p.introduction,
  );

  late String? _degree = widget.initialProfile.degree;
  late String? _academicYear = widget.initialProfile.academicYear;
  late int? _graduationYear = widget.initialProfile.graduationYear;
  late List<String> _skills = widget.initialProfile.skills;

  bool _saving = false;
  bool _saveFailed = false;

  TextEditingController _controller(String Function(UserProfile p) read) =>
      TextEditingController(text: read(widget.initialProfile));

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    _college.dispose();
    _branch.dispose();
    _introduction.dispose();
    super.dispose();
  }

  UserProfile get _draft => UserProfile(
    fullName: _name.text.trim(),
    targetRole: _role.text.trim(),
    college: _college.text.trim(),
    degree: _degree,
    branch: _branch.text.trim(),
    academicYear: _academicYear,
    graduationYear: _graduationYear,
    skills: List.unmodifiable(_skills),
    introduction: _introduction.text.trim(),
  );

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      await widget.onSave(_draft);
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _cancel() async {
    if (_saving) return;
    if (_draft != widget.initialProfile) {
      final discard = await showVoxoraConfirmDialog(
        context,
        title: 'Discard changes?',
        message: 'Your edits have not been saved.',
        confirmLabel: 'Discard',
        cancelLabel: 'Keep editing',
      );
      if (!discard || !mounted) return;
    }
    widget.onCancel();
  }

  List<int> get _graduationYears {
    final currentYear = DateTime.now().year;
    return [for (var y = currentYear - 6; y <= currentYear + 6; y++) y];
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FormSection(
              title: 'About you',
              child: ProfileFieldGrid(
                children: [
                  ProfileTextField(
                    key: const ValueKey('profile-name'),
                    label: 'Full name',
                    controller: _name,
                    validator: ProfileValidators.fullName,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                  ),
                  ProfileTextField(
                    key: const ValueKey('profile-role'),
                    label: 'Target role',
                    hintText: 'e.g. Backend Developer',
                    controller: _role,
                    validator: ProfileValidators.optionalText,
                  ),
                ],
              ),
            ),
            const SizedBox(height: VoxoraSpacing.md),
            _FormSection(
              title: 'Academic background',
              child: ProfileFieldGrid(
                children: [
                  ProfileTextField(
                    key: const ValueKey('profile-college'),
                    label: 'College or university',
                    controller: _college,
                    validator: ProfileValidators.optionalText,
                    textCapitalization: TextCapitalization.words,
                  ),
                  ProfileDropdown<String>(
                    label: 'Degree',
                    value: _degree,
                    options: _degrees,
                    onChanged: (value) => setState(() => _degree = value),
                  ),
                  ProfileTextField(
                    key: const ValueKey('profile-branch'),
                    label: 'Specialization',
                    hintText: 'e.g. Computer Science & Engineering',
                    controller: _branch,
                    validator: ProfileValidators.optionalText,
                  ),
                  ProfileDropdown<String>(
                    label: 'Academic year',
                    value: _academicYear,
                    options: _academicYears,
                    onChanged: (value) => setState(() => _academicYear = value),
                  ),
                  ProfileDropdown<int>(
                    label: 'Graduation year',
                    value: _graduationYear,
                    options: _graduationYears,
                    onChanged: (value) =>
                        setState(() => _graduationYear = value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: VoxoraSpacing.md),
            _FormSection(
              title: 'Skills & technologies',
              subtitle: 'Languages, frameworks, or subjects to be quizzed on',
              child: ProfileSkillsEditor(
                skills: _skills,
                onChanged: (skills) => setState(() => _skills = skills),
              ),
            ),
            const SizedBox(height: VoxoraSpacing.md),
            _FormSection(
              title: 'Short introduction',
              subtitle: 'Optional',
              child: ProfileTextField(
                key: const ValueKey('profile-introduction'),
                hintText: 'Your project focus or placement goals',
                semanticLabel: 'Short introduction',
                controller: _introduction,
                validator: ProfileValidators.introduction,
                textCapitalization: TextCapitalization.sentences,
                minLines: 3,
                maxLines: 5,
                maxLength: ProfileValidators.maxIntroductionLength,
              ),
            ),
            const SizedBox(height: VoxoraSpacing.md),
            if (_saveFailed) ...[
              const VoxoraNotice(
                message:
                    'Your profile could not be saved. Your edits are still '
                    'here, so you can try again.',
                isError: true,
              ),
              const SizedBox(height: VoxoraSpacing.md),
            ],
            Row(
              children: [
                Expanded(
                  child: VoxoraButton(
                    label: widget.cancelLabel,
                    variant: VoxoraButtonVariant.secondary,
                    onPressed: _saving ? null : _cancel,
                  ),
                ),
                const SizedBox(width: VoxoraSpacing.sm),
                Expanded(
                  child: VoxoraButton(
                    label: _saving ? 'Saving…' : 'Save profile',
                    icon: _saving ? null : LucideIcons.check,
                    onPressed: _saving ? null : _submit,
                  ),
                ),
              ],
            ),
            const SizedBox(height: VoxoraSpacing.md),
          ],
        ),
      ),
    );
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({required this.title, this.subtitle, required this.child});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return VoxoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VoxoraSectionHeader(title: title, subtitle: subtitle),
          const SizedBox(height: VoxoraSpacing.md),
          child,
        ],
      ),
    );
  }
}
