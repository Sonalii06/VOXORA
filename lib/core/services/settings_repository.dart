import 'package:flutter/foundation.dart';

import 'interview_models.dart';
import 'key_value_store.dart';

/// App-wide text size, applied on top of the system text scale.
enum TextSizePreference {
  compact('Compact', 0.9),
  standard('Default', 1),
  large('Large', 1.15);

  const TextSizePreference(this.label, this.scale);

  final String label;
  final double scale;
}

/// How fast questions are read aloud.
enum SpeechRate {
  slow('Slow', 0.8),
  normal('Normal', 1),
  fast('Fast', 1.25);

  const SpeechRate(this.label, this.factor);

  final String label;
  final double factor;
}

/// Starting values for every new interview setup.
@immutable
class InterviewDefaults {
  const InterviewDefaults({
    this.difficulty = InterviewDifficulty.intermediate,
    this.targetDuration = const Duration(minutes: 15),
    this.targetQuestions = 6,
    this.followUpProbing = true,
    this.pressureMode = false,
    this.useResumeContext = true,
    this.allowHints = false,
  });

  factory InterviewDefaults.fromJson(Map<String, Object?> json) {
    const fallback = InterviewDefaults();
    return InterviewDefaults(
      difficulty: _enumByName(
        InterviewDifficulty.values,
        json['difficulty'],
        fallback.difficulty,
      ),
      targetDuration: switch (json['targetMinutes']) {
        final int minutes when minutes > 0 => Duration(minutes: minutes),
        _ => fallback.targetDuration,
      },
      targetQuestions: switch (json['targetQuestions']) {
        final int count when count > 0 => count,
        _ => fallback.targetQuestions,
      },
      followUpProbing: _flag(json['followUpProbing'], fallback.followUpProbing),
      pressureMode: _flag(json['pressureMode'], fallback.pressureMode),
      useResumeContext: _flag(
        json['useResumeContext'],
        fallback.useResumeContext,
      ),
      allowHints: _flag(json['allowHints'], fallback.allowHints),
    );
  }

  final InterviewDifficulty difficulty;
  final Duration targetDuration;
  final int targetQuestions;
  final bool followUpProbing;
  final bool pressureMode;
  final bool useResumeContext;
  final bool allowHints;

  InterviewDefaults copyWith({
    InterviewDifficulty? difficulty,
    Duration? targetDuration,
    int? targetQuestions,
    bool? followUpProbing,
    bool? pressureMode,
    bool? useResumeContext,
    bool? allowHints,
  }) {
    return InterviewDefaults(
      difficulty: difficulty ?? this.difficulty,
      targetDuration: targetDuration ?? this.targetDuration,
      targetQuestions: targetQuestions ?? this.targetQuestions,
      followUpProbing: followUpProbing ?? this.followUpProbing,
      pressureMode: pressureMode ?? this.pressureMode,
      useResumeContext: useResumeContext ?? this.useResumeContext,
      allowHints: allowHints ?? this.allowHints,
    );
  }

  Map<String, Object?> toJson() => {
    'difficulty': difficulty.name,
    'targetMinutes': targetDuration.inMinutes,
    'targetQuestions': targetQuestions,
    'followUpProbing': followUpProbing,
    'pressureMode': pressureMode,
    'useResumeContext': useResumeContext,
    'allowHints': allowHints,
  };

  @override
  bool operator ==(Object other) =>
      other is InterviewDefaults &&
      other.difficulty == difficulty &&
      other.targetDuration == targetDuration &&
      other.targetQuestions == targetQuestions &&
      other.followUpProbing == followUpProbing &&
      other.pressureMode == pressureMode &&
      other.useResumeContext == useResumeContext &&
      other.allowHints == allowHints;

  @override
  int get hashCode => Object.hash(
    difficulty,
    targetDuration,
    targetQuestions,
    followUpProbing,
    pressureMode,
    useResumeContext,
    allowHints,
  );
}

/// User-controlled application preferences.
@immutable
class AppSettings {
  const AppSettings({
    this.textSize = TextSizePreference.standard,
    this.reduceMotion = false,
    this.notificationsEnabled = true,
    this.readsAloud = true,
    this.speechRate = SpeechRate.normal,
    this.interviewDefaults = const InterviewDefaults(),
  });

  factory AppSettings.fromJson(Map<String, Object?> json) {
    const fallback = AppSettings();
    return AppSettings(
      textSize: _enumByName(
        TextSizePreference.values,
        json['textSize'],
        fallback.textSize,
      ),
      reduceMotion: _flag(json['reduceMotion'], fallback.reduceMotion),
      notificationsEnabled: _flag(
        json['notificationsEnabled'],
        fallback.notificationsEnabled,
      ),
      readsAloud: _flag(json['readsAloud'], fallback.readsAloud),
      speechRate: _enumByName(
        SpeechRate.values,
        json['speechRate'],
        fallback.speechRate,
      ),
      interviewDefaults: switch (json['interviewDefaults']) {
        final Map<String, dynamic> defaults => InterviewDefaults.fromJson(
          defaults,
        ),
        _ => fallback.interviewDefaults,
      },
    );
  }

  final TextSizePreference textSize;
  final bool reduceMotion;
  final bool notificationsEnabled;

  /// Whether questions are spoken as well as shown.
  final bool readsAloud;
  final SpeechRate speechRate;
  final InterviewDefaults interviewDefaults;

  AppSettings copyWith({
    TextSizePreference? textSize,
    bool? reduceMotion,
    bool? notificationsEnabled,
    bool? readsAloud,
    SpeechRate? speechRate,
    InterviewDefaults? interviewDefaults,
  }) {
    return AppSettings(
      textSize: textSize ?? this.textSize,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      readsAloud: readsAloud ?? this.readsAloud,
      speechRate: speechRate ?? this.speechRate,
      interviewDefaults: interviewDefaults ?? this.interviewDefaults,
    );
  }

  Map<String, Object?> toJson() => {
    'textSize': textSize.name,
    'reduceMotion': reduceMotion,
    'notificationsEnabled': notificationsEnabled,
    'readsAloud': readsAloud,
    'speechRate': speechRate.name,
    'interviewDefaults': interviewDefaults.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.textSize == textSize &&
      other.reduceMotion == reduceMotion &&
      other.notificationsEnabled == notificationsEnabled &&
      other.readsAloud == readsAloud &&
      other.speechRate == speechRate &&
      other.interviewDefaults == interviewDefaults;

  @override
  int get hashCode => Object.hash(
    textSize,
    reduceMotion,
    notificationsEnabled,
    readsAloud,
    speechRate,
    interviewDefaults,
  );
}

bool _flag(Object? value, bool fallback) => value is bool ? value : fallback;

T _enumByName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  return fallback;
}

/// Contract for loading and storing [AppSettings].
abstract interface class SettingsRepository {
  /// Whether saved settings survive an app restart.
  bool get isPersistent;

  /// Returns default [AppSettings] when nothing has been saved.
  Future<AppSettings> loadSettings();

  Future<void> saveSettings(AppSettings settings);
}

/// [SettingsRepository] storing preferences as JSON in a [KeyValueStore].
class LocalSettingsRepository implements SettingsRepository {
  const LocalSettingsRepository(this._store);

  static const String storageKey = 'voxora.settings';

  final KeyValueStore _store;

  @override
  bool get isPersistent => _store.isPersistent;

  @override
  Future<AppSettings> loadSettings() async {
    final json = await _store.readJson(storageKey);
    return json == null ? const AppSettings() : AppSettings.fromJson(json);
  }

  @override
  Future<void> saveSettings(AppSettings settings) =>
      _store.writeJson(storageKey, settings.toJson());
}
