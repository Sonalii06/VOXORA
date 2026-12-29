import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/mock/mock_services.dart';
import '../../../../core/services/auth_repository.dart';
import '../../../../core/state/auth_controller.dart';
import '../../../../core/widgets/voxora_feedback.dart';
import 'settings_section.dart';
import '../../../../core/services/data_export.dart';

/// Signed-in account with log out and permanent deletion.
class AccountSection extends ConsumerStatefulWidget {
  const AccountSection({super.key});

  @override
  ConsumerState<AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends ConsumerState<AccountSection> {
  bool _busy = false;

  Future<void> _run(Future<void> Function(AuthRepository auth) action) async {
    setState(() => _busy = true);
    try {
      await action(ref.read(authRepositoryProvider));
      if (mounted) ref.read(authSessionProvider.notifier).sync();
    } on AuthFailure catch (failure) {
      if (mounted) showVoxoraMessage(context, failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export() async {
    final read = ref.read(accountDataReaderProvider);
    if (read == null) return;
    setState(() => _busy = true);
    var message = 'Your data was saved.';
    try {
      final saved = await ref.read(fileSaverProvider)(
        'voxora-data.json',
        encodeAccountData(await read()),
      );
      if (!saved) return;
    } catch (_) {
      message = 'Your data could not be saved. Try again.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (mounted) showVoxoraMessage(context, message);
  }

  Future<void> _delete() async {
    final confirmed = await showVoxoraConfirmDialog(
      context,
      title: 'Delete your account?',
      message:
          'Your profile, resume, repository analyses, interviews, practice, '
          'and scores are permanently deleted. This cannot be undone.',
      confirmLabel: 'Delete account',
    );
    if (confirmed && mounted) await _run((auth) => auth.deleteAccount());
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authSessionProvider).user;
    if (user == null) return const SizedBox.shrink();
    return SettingsSection(
      title: 'Account',
      subtitle: user.email,
      children: [
        SettingsActionTile(
          icon: LucideIcons.logOut,
          title: 'Log out',
          onTap: _busy ? null : () => _run((auth) => auth.signOut()),
        ),
        SettingsActionTile(
          icon: LucideIcons.monitorOff,
          title: 'Log out on every device',
          onTap: _busy
              ? null
              : () => _run((auth) => auth.signOut(everywhere: true)),
        ),
        if (ref.watch(accountDataReaderProvider) != null)
          SettingsActionTile(
            icon: LucideIcons.download,
            title: 'Download my data',
            subtitle: 'Everything stored about you, as a JSON file',
            onTap: _busy ? null : _export,
          ),
        SettingsActionTile(
          icon: LucideIcons.userX,
          title: _busy ? 'One moment…' : 'Delete account and data',
          isDestructive: true,
          onTap: _busy ? null : _delete,
        ),
      ],
    );
  }
}
