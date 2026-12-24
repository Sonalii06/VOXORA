import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/mock/mock_services.dart';
import '../../../../core/services/voice_service.dart';
import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/widgets/voxora_button.dart';
import '../../../../core/widgets/voxora_card.dart';

/// Records a short phrase and shows what was heard.
class MicrophoneCheck extends ConsumerStatefulWidget {
  const MicrophoneCheck({super.key});

  @override
  ConsumerState<MicrophoneCheck> createState() => _MicrophoneCheckState();
}

class _MicrophoneCheckState extends ConsumerState<MicrophoneCheck> {
  late final VoiceService _voice = ref.read(voiceServiceProvider);
  final List<StreamSubscription<Object?>> _subscriptions = [];
  bool _isListening = false;
  bool _isDone = false;
  String _heard = '';
  VoiceProblem? _problem;

  @override
  void initState() {
    super.initState();
    _subscriptions
      ..add(
        _voice.transcriptStream.listen((words) {
          if (_isListening) setState(() => _heard = words);
        }),
      )
      ..add(
        _voice.problemStream.listen(
          (problem) => setState(() {
            _problem = problem;
            _isListening = false;
          }),
        ),
      );
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    if (_isListening) unawaited(_voice.stop());
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _heard = '';
      _problem = null;
      _isDone = false;
    });
    final available = await _voice.checkAvailability();
    if (!mounted) return;
    if (!available) {
      setState(() => _problem = _voice.lastProblem ?? VoiceProblem.unsupported);
      return;
    }
    setState(() => _isListening = true);
    await _voice.startListening();
  }

  Future<void> _stop() async {
    final heard = await _voice.stopListening();
    if (!mounted) return;
    setState(() {
      _isListening = false;
      _isDone = true;
      _heard = heard;
    });
  }

  String get _message {
    if (_isListening) return _heard.isEmpty ? 'Say anything…' : _heard;
    return switch (_problem) {
      VoiceProblem.permissionDenied =>
        'Microphone access is off. Allow it in your browser or phone '
            'settings. You can still type your answers.',
      VoiceProblem.unsupported =>
        'Speech recognition is not available here. You can type your answers.',
      VoiceProblem.interrupted => 'Listening stopped. Try once more.',
      null when _isDone && _heard.isNotEmpty => 'Heard: “$_heard”',
      null when _isDone =>
        'Nothing was heard. Move closer to the microphone and try again.',
      null => 'Say a few words to make sure you can be heard.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final worked = _isDone && _heard.isNotEmpty && _problem == null;
    return VoxoraCard(
      child: Row(
        children: [
          Icon(
            worked ? LucideIcons.circleCheck : LucideIcons.mic,
            size: 20,
            color: worked || _isListening
                ? VoxoraColors.success
                : VoxoraColors.textSecondary,
          ),
          const SizedBox(width: VoxoraSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Microphone', style: VoxoraTypography.titleMedium),
                const SizedBox(height: 2),
                Text(_message, style: VoxoraTypography.bodyMedium),
              ],
            ),
          ),
          const SizedBox(width: VoxoraSpacing.sm),
          VoxoraButton(
            label: _isListening ? 'Stop' : 'Test',
            variant: VoxoraButtonVariant.secondary,
            onPressed: _isListening ? _stop : _start,
          ),
        ],
      ),
    );
  }
}
