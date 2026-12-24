import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/voxora_colors.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../application/live_interview_controller.dart';

/// Shows whose turn it is. Bars move only while someone is meant to speak and
/// stay still when reduced motion is on.
class VoiceActivity extends StatefulWidget {
  const VoiceActivity({super.key, required this.phase});

  final InterviewPhase phase;

  @override
  State<VoiceActivity> createState() => _VoiceActivityState();
}

class _VoiceActivityState extends State<VoiceActivity>
    with SingleTickerProviderStateMixin {
  static const int _barCount = 7;

  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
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
      InterviewPhase.listening => ('Listening', VoxoraColors.success),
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
        ExcludeSemantics(
          child: SizedBox(
            height: 40,
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, _) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _barCount; i++)
                    Container(
                      width: 4,
                      height: _barHeight(i),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: VoxoraSpacing.borderRadiusPill,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: VoxoraSpacing.xs),
        Semantics(
          liveRegion: true,
          child: Text(
            label,
            style: VoxoraTypography.labelMedium.copyWith(color: color),
          ),
        ),
      ],
    );
  }

  double _barHeight(int index) {
    if (!_isLive) return 6;
    final angle = _animation.value * 2 * math.pi + index * 0.9;
    return 14 + 12 * math.sin(angle).abs();
  }
}
