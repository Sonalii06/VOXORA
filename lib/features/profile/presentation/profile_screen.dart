import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/layout/voxora_breakpoints.dart';
import '../../../core/mock/mock_services.dart';
import '../../../core/services/profile_repository.dart';
import '../../../core/state/user_profile_controller.dart';
import '../../../core/theme/voxora_colors.dart';
import '../../../core/theme/voxora_spacing.dart';
import '../../../core/theme/voxora_typography.dart';
import '../../../core/widgets/voxora_back_button.dart';
import '../../../core/widgets/voxora_button.dart';
import '../../../core/widgets/voxora_empty_state.dart';
import '../../../core/widgets/voxora_feedback.dart';
import '../../../core/widgets/voxora_notice.dart';
import '../../../core/widgets/voxora_skeleton_box.dart';
import 'widgets/profile_details.dart';
import 'widgets/profile_form.dart';
import '../../../core/widgets/voxora_page.dart';

/// Screen 10 — User Profile.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  static const double _maxContentWidth = 720;

  bool _editing = false;

  void _startEditing() => setState(() => _editing = true);

  void _stopEditing() => setState(() => _editing = false);

  Future<void> _save(UserProfile profile) async {
    await ref.read(userProfileProvider.notifier).save(profile);
    if (!mounted) return;
    _stopEditing();
    showVoxoraMessage(context, 'Profile saved');
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(userProfileProvider);
    final profile = profileAsync.value;
    final canEdit = !_editing && profile != null && !profile.isEmpty;

    return Scaffold(
      backgroundColor: VoxoraColors.background,
      appBar: AppBar(
        leading: const VoxoraBackButton(),
        title: Text(
          _editing ? 'Edit profile' : 'Profile',
          style: VoxoraTypography.titleLarge,
        ),
        actions: [
          if (canEdit)
            IconButton(
              onPressed: _startEditing,
              icon: const Icon(LucideIcons.pencil, size: 18),
              tooltip: 'Edit profile',
            ),
        ],
      ),
      body: VoxoraPageBody(
        child: profileAsync.when(
          loading: () => const _ProfileLoadingState(),
          error: (error, _) => VoxoraEmptyState(
            icon: LucideIcons.circleAlert,
            title: 'Could not load your profile',
            message: 'Nothing was changed. Try loading it again.',
            action: VoxoraButton(
              label: 'Retry',
              icon: LucideIcons.refreshCw,
              onPressed: () => ref.invalidate(userProfileProvider),
            ),
          ),
          data: _buildLoaded,
        ),
      ),
    );
  }

  Widget _buildLoaded(UserProfile profile) {
    if (!_editing && profile.isEmpty) {
      return VoxoraEmptyState(
        icon: LucideIcons.user,
        title: 'Set up your profile',
        message:
            'Add your background, target role, and skills so your interview '
            'practice reflects you.',
        action: VoxoraButton(
          label: 'Add your details',
          icon: LucideIcons.pencil,
          onPressed: _startEditing,
        ),
      );
    }

    final isPersistent = ref.watch(profileRepositoryProvider).isPersistent;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: VoxoraBreakpoints.pageInsets(
          constraints.maxWidth,
          maxContentWidth: _maxContentWidth,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!isPersistent) ...[
              const VoxoraNotice(
                message:
                    'Demo storage: your profile is kept until you close the '
                    'app.',
              ),
              const SizedBox(height: VoxoraSpacing.md),
            ],
            if (_editing)
              ProfileForm(
                initialProfile: profile,
                onSave: _save,
                onCancel: _stopEditing,
              )
            else
              ProfileDetails(profile: profile),
          ],
        ),
      ),
    );
  }
}

class _ProfileLoadingState extends StatelessWidget {
  const _ProfileLoadingState();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: VoxoraBreakpoints.pageInsets(
          constraints.maxWidth,
          maxContentWidth: _ProfileScreenState._maxContentWidth,
        ),
        children: const [
          VoxoraSkeletonBox(height: 96),
          SizedBox(height: VoxoraSpacing.md),
          VoxoraSkeletonBox(height: 220),
          SizedBox(height: VoxoraSpacing.md),
          VoxoraSkeletonBox(height: 120),
        ],
      ),
    );
  }
}
