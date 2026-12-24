import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/mock/mock_services.dart';
import 'settings_section.dart';

enum _VoiceCheck { idle, checking, ready, unavailable, failed }

/// Runs the active voice service's availability check on demand.
class VoiceCheckTile extends ConsumerStatefulWidget {
  const VoiceCheckTile({super.key});

  @override
  ConsumerState<VoiceCheckTile> createState() => _VoiceCheckTileState();
}

class _VoiceCheckTileState extends ConsumerState<VoiceCheckTile> {
  _VoiceCheck _check = _VoiceCheck.idle;

  Future<void> _run() async {
    setState(() => _check = _VoiceCheck.checking);
    try {
      final available = await ref
          .read(voiceServiceProvider)
          .checkAvailability();
      if (!mounted) return;
      setState(() {
        _check = available ? _VoiceCheck.ready : _VoiceCheck.unavailable;
      });
    } catch (_) {
      if (mounted) setState(() => _check = _VoiceCheck.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The demo service never opens the microphone, so say so in the result.
    final isDemo = ref.watch(voiceServiceProvider) is MockVoiceService;

    return SettingsActionTile(
      icon: LucideIcons.mic,
      title: 'Check microphone',
      subtitle: switch (_check) {
        _VoiceCheck.idle => 'Confirm audio capture is ready',
        _VoiceCheck.checking => 'Checking…',
        _VoiceCheck.ready =>
          isDemo
              ? 'Demo voice service; no microphone was tested'
              : 'Ready to record',
        _VoiceCheck.unavailable =>
          isDemo
              ? 'Demo voice service; no microphone was tested'
              : 'Unavailable. Check microphone permission',
        _VoiceCheck.failed => 'Check failed. Tap to try again',
      },
      onTap: _check == _VoiceCheck.checking ? null : _run,
    );
  }
}
