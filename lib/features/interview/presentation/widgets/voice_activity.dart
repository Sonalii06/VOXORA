import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../application/live_interview_controller.dart';
import '../../../../core/widgets/dots/dot_wave.dart';

/// Shows whose turn it is: red dots for VOXORA, white for the candidate.
///
/// The wave moves only while someone is meant to speak, and stays still when
/// reduced motion is on.
class VoiceActivity extends StatefulWidget {
  const VoiceActivity({super.key, required this.phase});

  final InterviewPhase phase;

  @override
  State<VoiceActivity> createState() => _VoiceActivityState();
}

class _VoiceActivityState extends State<VoiceActivity>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  bool get _isLive =>
      widget.phase == InterviewPhase.asking ||
      widget.phase == InterviewPhase.listening;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(VoiceActivity oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (_isLive && !MediaQuery.disableAnimationsOf(context)) {
      if (!_animation.isAnimating) _animation.repeat();
    } else {
      _animation.stop();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (widget.phase) {
      InterviewPhase.asking => ('VOXORA is speaking', VoxoraColors.primary),
      InterviewPhase.listening => ('Listening', VoxoraColors.textPrimary),
      InterviewPhase.reviewing => (
        'Check your answer',
        VoxoraColors.textSecondary,
      ),
      InterviewPhase.submitting => (
        'Thinking about your answer…',
        VoxoraColors.textSecondary,
      ),
      InterviewPhase.paused => ('Paused', VoxoraColors.textSecondary),
      _ => ('', VoxoraColors.textSecondary),
    };

    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: _isLive ? 1 : 0.06),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          builder: (context, amplitude, _) => AnimatedBuilder(
            animation: _animation,
            builder: (context, _) => DotWave(
              height: 136,
              pitch: 9,
              color: color,
              phase: _animation.value,
              amplitude: amplitude,
            ),
          ),
        ),
        const SizedBox(height: VoxoraSpacing.xs),
        Semantics(
          liveRegion: true,
          child: Text(
            label,
            style: VoxoraTypography.monoMedium.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
