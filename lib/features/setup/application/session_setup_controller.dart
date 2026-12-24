import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/mock/sample_data.dart';
import '../../../core/services/interview_models.dart';
import '../../../core/services/settings_repository.dart';
import '../../../core/state/app_settings_controller.dart';

/// Holds the active [SessionConfiguration] across Screens 13–17.
final sessionSetupProvider =
    NotifierProvider<SessionSetupController, SessionConfiguration>(
      SessionSetupController.new,
    );

/// State controller managing new interview configuration selections.
class SessionSetupController extends Notifier<SessionConfiguration> {
  static const List<Duration> durationOptions = [
    Duration(minutes: 10),
    Duration(minutes: 15),
    Duration(minutes: 20),
    Duration(minutes: 30),
  ];

  static const List<int> questionOptions = [4, 6, 8, 10];

  @override
  SessionConfiguration build() =>
      _configurationFrom(ref.watch(interviewDefaultsProvider));

  static SessionConfiguration _configurationFrom(InterviewDefaults defaults) {
    return SessionConfiguration(
      mode: InterviewMode.viva,
      topic: VoxoraSampleData.vivaTopics.first,
      difficulty: defaults.difficulty,
      targetQuestions: defaults.targetQuestions,
      targetDuration: defaults.targetDuration,
      followUpProbing: defaults.followUpProbing,
      pressureMode: defaults.pressureMode,
      useResumeContext: defaults.useResumeContext,
      allowHints: defaults.allowHints,
    );
  }

  /// Selects an interview format and switches the topic if it isn't valid
  /// for the new mode.
  void selectMode(InterviewMode mode) {
    final validTopics = VoxoraSampleData.topicsForMode(mode);
    final nextTopic = validTopics.contains(state.topic)
        ? state.topic
        : validTopics.first;
    state = state.copyWith(mode: mode, topic: nextTopic);
  }

  /// Applies a mode passed via route query parameter (e.g., `?mode=technical`).
  void applyModeParam(String? modeParam) {
    if (modeParam == null || modeParam.isEmpty) return;
    for (final mode in InterviewMode.values) {
      if (mode.name == modeParam) {
        if (state.mode != mode) {
          selectMode(mode);
        }
        return;
      }
    }
  }

  void selectTopic(String topic) {
    final trimmed = topic.trim();
    if (trimmed.isEmpty) return;
    state = state.copyWith(topic: trimmed);
  }

  void selectDifficulty(InterviewDifficulty difficulty) {
    state = state.copyWith(difficulty: difficulty);
  }

  void selectDuration(Duration duration) {
    state = state.copyWith(targetDuration: duration);
  }

  void selectQuestionCount(int count) {
    state = state.copyWith(targetQuestions: count);
  }

  void toggleFollowUpProbing(bool value) {
    state = state.copyWith(followUpProbing: value);
  }

  void togglePressureMode(bool value) {
    state = state.copyWith(pressureMode: value);
  }

  void toggleUseResumeContext(bool value) {
    state = state.copyWith(useResumeContext: value);
  }

  void toggleAllowHints(bool value) {
    state = state.copyWith(allowHints: value);
  }

  /// Applies every preference at once, keeping the format and topic.
  void applyPreferences(InterviewDefaults preferences) {
    state = _configurationFrom(preferences)
        .copyWith(mode: state.mode, topic: state.topic);
  }

  void reset() {
    state = _configurationFrom(ref.read(interviewDefaultsProvider));
  }
}
