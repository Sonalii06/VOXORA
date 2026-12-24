import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/config/app_constants.dart';
import '../../../../core/mock/mock_services.dart';
import '../../../../core/services/interview_engine.dart';
import '../../../../core/services/interview_models.dart';
import '../../../../core/state/session_history_controller.dart';
import '../../../../core/theme/voxora_spacing.dart';
import '../../../../core/theme/voxora_typography.dart';
import '../../../../core/widgets/voxora_button.dart';
import '../../../../core/widgets/voxora_card.dart';
import '../../../../core/widgets/voxora_notice.dart';

/// Explains a missing score and offers the next step.
class NotScoredCard extends ConsumerStatefulWidget {
  const NotScoredCard({super.key, required this.session});

  final InterviewSessionRecord session;

  @override
  ConsumerState<NotScoredCard> createState() => _NotScoredCardState();
}

class _NotScoredCardState extends ConsumerState<NotScoredCard> {
  bool _busy = false;
  String? _error;

  Future<void> _evaluate() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(interviewEngineProvider)
          .finish(
            sessionId: widget.session.id,
            elapsed: widget.session.duration,
          );
      await ref.read(sessionRecordsProvider.notifier).refresh();
    } on InterviewException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = ref.watch(interviewEngineProvider).isDemo;
    final isUnfinished = widget.session.stage == SessionStage.inProgress;
    final error = _error;
    return VoxoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isUnfinished ? 'This interview is not finished' : 'Not scored yet',
            style: VoxoraTypography.titleMedium,
          ),
          const SizedBox(height: VoxoraSpacing.xs),
          Text(
            isDemo
                ? 'Demo mode cannot judge answers, so no score was given.'
                : isUnfinished
                ? 'Your answers so far are saved. Pick up where you stopped.'
                : 'Your answers are saved, but the evaluation did not finish.',
            style: VoxoraTypography.bodyMedium,
          ),
          if (error != null) ...[
            const SizedBox(height: VoxoraSpacing.md),
            VoxoraNotice(message: error, isError: true),
          ],
          if (!isDemo) ...[
            const SizedBox(height: VoxoraSpacing.md),
            VoxoraButton(
              label: isUnfinished
                  ? 'Continue interview'
                  : _busy
                  ? 'Evaluating…'
                  : 'Score this interview',
              icon: isUnfinished ? LucideIcons.play : LucideIcons.refreshCw,
              onPressed: _busy
                  ? null
                  : isUnfinished
                  ? () =>
                        context.go(AppRoutes.resumeInterview(widget.session.id))
                  : _evaluate,
            ),
          ],
        ],
      ),
    );
  }
}
