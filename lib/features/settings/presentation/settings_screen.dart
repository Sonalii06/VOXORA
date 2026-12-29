import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config/app_constants.dart';
import '../../../core/layout/voxora_breakpoints.dart';
import '../../../core/mock/mock_services.dart';
import '../../../core/services/settings_repository.dart';
import '../../../core/state/app_settings_controller.dart';
import '../../../core/state/auth_controller.dart';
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
import '../../../core/widgets/voxora_switch_tile.dart';
import 'widgets/account_section.dart';
import 'widgets/interview_defaults_section.dart';
import 'widgets/settings_section.dart';
import 'widgets/voice_check_tile.dart';
import '../../../core/widgets/voxora_page.dart';

const double _maxContentWidth = 720;

/// Screen 11 — Application Settings.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(appSettingsProvider);

    return Scaffold(
      backgroundColor: VoxoraColors.background,
      appBar: AppBar(
        leading: const VoxoraBackButton(),
        title: const Text('Settings', style: VoxoraTypography.titleLarge),
      ),
      body: VoxoraPageBody(
        child: settingsAsync.when(
          loading: () => const _SettingsLoadingState(),
          error: (error, _) => VoxoraEmptyState(
            icon: LucideIcons.circleAlert,
            title: 'Could not load settings',
            message: 'Default preferences are in use for now.',
            action: VoxoraButton(
              label: 'Retry',
              icon: LucideIcons.refreshCw,
              onPressed: () => ref.invalidate(appSettingsProvider),
            ),
          ),
          data: (settings) => _SettingsContent(settings: settings),
        ),
      ),
    );
  }
}

class _SettingsContent extends ConsumerWidget {
  const _SettingsContent({required this.settings});

  final AppSettings settings;

  Future<void> _change(
    BuildContext context,
    WidgetRef ref,
    AppSettings Function(AppSettings current) change,
  ) async {
    try {
      await ref.read(appSettingsProvider.notifier).change(change);
    } catch (_) {
      if (context.mounted) {
        showVoxoraMessage(context, 'That change could not be saved.');
      }
    }
  }

  Future<void> _resetSettings(BuildContext context, WidgetRef ref) async {
    final confirmed = await showVoxoraConfirmDialog(
      context,
      title: 'Reset all settings?',
      message:
          'Display, notification, and interview preferences return to their '
          'defaults. Your profile is not affected.',
      confirmLabel: 'Reset',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(appSettingsProvider.notifier).reset();
      if (context.mounted) showVoxoraMessage(context, 'Settings reset');
    } catch (_) {
      if (context.mounted) {
        showVoxoraMessage(context, 'Settings could not be reset.');
      }
    }
  }

  Future<void> _deleteProfile(BuildContext context, WidgetRef ref) async {
    final confirmed = await showVoxoraConfirmDialog(
      context,
      title: 'Delete your profile?',
      message:
          'Your name, academic details, skills, and introduction are removed. '
          'This cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(userProfileProvider.notifier).clear();
      if (context.mounted) showVoxoraMessage(context, 'Profile deleted');
    } catch (_) {
      if (context.mounted) {
        showVoxoraMessage(context, 'Your profile could not be deleted.');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPersistent = ref.watch(settingsRepositoryProvider).isPersistent;
    final profile = ref.watch(userProfileProvider).value;
    final hasProfile = profile != null && !profile.isEmpty;

    void change(AppSettings Function(AppSettings current) change) =>
        _change(context, ref, change);

    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: VoxoraBreakpoints.pageInsets(
          constraints.maxWidth,
          maxContentWidth: _maxContentWidth,
        ),
        children: [
          if (!isPersistent) ...[
            const VoxoraNotice(
              message:
                  'Demo storage: changes apply now and are kept until you '
                  'close the app.',
            ),
            const SizedBox(height: VoxoraSpacing.lg),
          ],
          SettingsSection(
            title: 'Appearance',
            subtitle: 'VOXORA uses a dark theme',
            children: [
              SettingsChoiceRow<TextSizePreference>(
                icon: LucideIcons.type,
                title: 'Text size',
                value: settings.textSize,
                options: TextSizePreference.values,
                labelOf: (size) => size.label,
                onSelected: (size) => change((s) => s.copyWith(textSize: size)),
              ),
              VoxoraSwitchTile(
                icon: LucideIcons.pause,
                title: 'Reduce motion',
                subtitle: 'Skip page transition animations',
                value: settings.reduceMotion,
                onChanged: (value) =>
                    change((s) => s.copyWith(reduceMotion: value)),
              ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.xl),
          SettingsSection(
            title: 'Notifications',
            children: [
              VoxoraSwitchTile(
                icon: LucideIcons.bell,
                title: 'In-app notifications',
                subtitle: 'Updates and the unread dot',
                value: settings.notificationsEnabled,
                onChanged: (value) =>
                    change((s) => s.copyWith(notificationsEnabled: value)),
              ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.xl),
          InterviewDefaultsSection(
            defaults: settings.interviewDefaults,
            onChanged: (update) => change(
              (s) => s.copyWith(interviewDefaults: update(s.interviewDefaults)),
            ),
          ),
          const SizedBox(height: VoxoraSpacing.xl),
          SettingsSection(
            title: 'Audio',
            children: [
              VoxoraSwitchTile(
                icon: LucideIcons.volume2,
                title: 'Read questions aloud',
                subtitle: 'Turn off to read them yourself',
                value: settings.readsAloud,
                onChanged: (value) =>
                    change((s) => s.copyWith(readsAloud: value)),
              ),
              SettingsChoiceRow<SpeechRate>(
                icon: LucideIcons.gauge,
                title: 'Speaking speed',
                value: settings.speechRate,
                options: SpeechRate.values,
                labelOf: (rate) => rate.label,
                onSelected: (rate) =>
                    change((s) => s.copyWith(speechRate: rate)),
              ),
              const VoiceCheckTile(),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.xl),
          SettingsSection(
            title: 'Profile and data',
            children: [
              SettingsActionTile(
                icon: LucideIcons.user,
                title: 'Edit profile',
                onTap: () => context.push(AppRoutes.profile),
              ),
              SettingsActionTile(
                icon: LucideIcons.trash2,
                title: 'Delete profile',
                subtitle: hasProfile ? null : 'No profile saved',
                isDestructive: true,
                onTap: hasProfile ? () => _deleteProfile(context, ref) : null,
              ),
              SettingsActionTile(
                icon: LucideIcons.rotateCcw,
                title: 'Reset settings',
                isDestructive: true,
                onTap: settings == const AppSettings()
                    ? null
                    : () => _resetSettings(context, ref),
              ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.xl),
          if (ref.watch(authSessionProvider).user != null) ...[
            const AccountSection(),
            const SizedBox(height: VoxoraSpacing.xl),
          ],
          SettingsSection(
            title: 'About',
            children: [
              const SettingsInfoRow(
                title: AppConstants.appName,
                subtitle: AppConstants.tagline,
                value: 'v${AppConstants.version}',
              ),
              SettingsActionTile(
                icon: LucideIcons.lock,
                title: 'Privacy policy',
                onTap: () => context.push(AppRoutes.privacy),
              ),
              SettingsActionTile(
                icon: LucideIcons.scale,
                title: 'Terms of use',
                onTap: () => context.push(AppRoutes.terms),
              ),
              SettingsActionTile(
                icon: LucideIcons.fileText,
                title: 'Open-source licenses',
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: AppConstants.appName,
                  applicationVersion: AppConstants.version,
                ),
              ),
            ],
          ),
          const SizedBox(height: VoxoraSpacing.md),
        ],
      ),
    );
  }
}

class _SettingsLoadingState extends StatelessWidget {
  const _SettingsLoadingState();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: VoxoraBreakpoints.pageInsets(
          constraints.maxWidth,
          maxContentWidth: _maxContentWidth,
        ),
        children: const [
          VoxoraSkeletonBox(height: 140),
          SizedBox(height: VoxoraSpacing.xl),
          VoxoraSkeletonBox(height: 72),
          SizedBox(height: VoxoraSpacing.xl),
          VoxoraSkeletonBox(height: 320),
        ],
      ),
    );
  }
}
